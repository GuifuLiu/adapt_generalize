package controllers;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import play.libs.Json;
import play.mvc.*;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.nio.file.*;
import java.nio.file.attribute.PosixFilePermissions;
import java.time.Instant;
import java.util.UUID;

/** Durable, immutable local response storage for the existing HTML experiment. */
public class LocalStudyController extends Controller {
    private static final Object LOCK = new Object();
    private final Path directory = Paths.get(System.getenv().getOrDefault("STUDY_DATA_DIR", "/data/responses"));

    public Result health() { return ok(Json.newObject().put("service", "lingoturk-local-study")); }

    @BodyParser.Of(value = BodyParser.Json.class)
    public Result submit() {
        JsonNode payload = request().body().asJson();
        if (payload == null || !payload.isObject()) return badRequest("Expected a JSON object");
        String id = payload.path("submission_id").asText();
        try { if (!UUID.fromString(id).toString().equals(id)) return badRequest("Invalid submission id"); }
        catch (IllegalArgumentException e) { return badRequest("Invalid submission id"); }
        if (!payload.path("study").asText().matches("adapt-generalize-cond-[0-3]") ||
            !payload.path("data").isObject() || !payload.path("data").path("trials").isArray() ||
            !payload.path("data").path("exp_trials").isArray() ||
            payload.path("prolific").path("PROLIFIC_PID").asText().trim().isEmpty()) {
            return badRequest("Missing study data or participant id");
        }
        Path target = directory.resolve(id + ".json");
        synchronized (LOCK) {
            Path temporary = null;
            try {
                Files.createDirectories(directory);
                if (Files.exists(target)) {
                    JsonNode existing = Json.parse(Files.readAllBytes(target));
                    if (!payload.equals(existing.path("payload"))) return status(409, "Submission id already used");
                } else {
                    ObjectNode record = Json.newObject();
                    record.put("received_at", Instant.now().toString());
                    record.put("storage_version", 1);
                    record.set("payload", payload);
                    temporary = Files.createTempFile(directory, ".saving-", ".tmp",
                        PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rw-------")));
                    byte[] bytes = Json.stringify(record).getBytes(java.nio.charset.StandardCharsets.UTF_8);
                    try (FileChannel file = FileChannel.open(temporary, StandardOpenOption.WRITE)) {
                        ByteBuffer buffer = ByteBuffer.wrap(bytes);
                        while (buffer.hasRemaining()) file.write(buffer);
                        file.force(true);
                    }
                    Files.move(temporary, target, StandardCopyOption.ATOMIC_MOVE);
                }
                // Sync directory entries before acknowledging, including retried requests.
                try (FileChannel dir = FileChannel.open(directory, StandardOpenOption.READ)) { dir.force(true); }
            } catch (Exception e) {
                play.Logger.error("Local study response could not be saved", e);
                return internalServerError("Response not confirmed saved; retry");
            } finally {
                if (temporary != null) try { Files.deleteIfExists(temporary); } catch (Exception ignored) {}
            }
        }
        ObjectNode result = Json.newObject().put("saved", true).put("submission_id", id);
        String completion = System.getenv().getOrDefault("PROLIFIC_COMPLETION_URL", "");
        if (payload.path("data").path("failure_mode").isNull() &&
            completion.matches("https://app\\.prolific\\.(com|co)/submissions/complete\\?cc=[A-Za-z0-9]+")) {
            result.put("completion_url", completion);
        }
        return ok(result).withHeader("Cache-Control", "no-store");
    }
}

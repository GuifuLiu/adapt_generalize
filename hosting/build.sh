#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source_dir="${LINGOTURK_SOURCE:-/scratch/guiliu/Lingoturk/lingoturk}"
if [[ ! -f "$source_dir/build.sbt" ]]; then
  echo "Clone https://github.com/FlorianPusse/Lingoturk.git into /scratch/guiliu/Lingoturk first." >&2
  exit 1
fi
cp lingoturk-overlay/controllers/LocalStudyController.java "$source_dir/app/controllers/LocalStudyController.java"
cp lingoturk-overlay/evolutions/1.sql "$source_dir/conf/evolutions/default/1.sql"
# Activator's obsolete UI plugin is unrelated to production hosting and its
# sbt-core-next artifact is no longer available from the upstream repositories.
if [[ -f "$source_dir/project/sbt-ui.sbt" ]]; then
  mv "$source_dir/project/sbt-ui.sbt" "$source_dir/project/sbt-ui.sbt.disabled"
fi
python3 - "$source_dir/conf/routes" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
for route in ['GET /study-api/health controllers.LocalStudyController.health()',
              'POST /study-api/submit controllers.LocalStudyController.submit()']:
    if route not in s:
        s += '\n' + route + '\n'
p.write_text(s)
initialization = p.parents[1] / 'app/services/AppInitalizationService.java'
s = initialization.read_text()
s = s.replace('new User("admin", "admin")',
              'new User("admin", System.getenv("LINGOTURK_ADMIN_PASSWORD"))')
initialization.write_text(s)
PY
docker run --rm --name adapt-lingoturk-build \
  --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$source_dir:/app" -v "$PWD/repositories:/config/repositories:ro" \
  -w /app eclipse-temurin:8-jdk \
  ./sbt -Dsbt.global.base=/app/.sbt -Dsbt.ivy.home=/app/.ivy2 \
  -Dsbt.override.build.repos=true -Dsbt.repository.config=/config/repositories \
  -Dsbt.log.noformat=true stage

# --- Created by Ebean DDL
# To stop Ebean DDL generation, remove this comment and start using Evolutions

# --- !Ups

create table groups (
  dtype                         varchar(50) not null,
  partid                        integer not null,
  availability                  integer not null,
  disabled                      boolean default false not null,
  filename                      varchar(255),
  listnumber                    integer,
  maxworkingtime                integer default -1,
  maxparticipants               integer default -1,
  constraint pk_groups primary key (partid)
);
create sequence groups_seq;

create table lingoexpmodels (
  lingoexpmodelid               integer not null,
  name                          varchar(255),
  description                   TEXT,
  nameonamt                     varchar(255),
  descriptiononamt              varchar(255),
  additionalexplanations        TEXT,
  experimenttype                varchar(255),
  listtype                      varchar(255) default 'DISJOINT LISTS',
  owner                         varchar(255),
  access                        varchar(7),
  allowedgroups                 TEXT,
  allowedexperimenters          TEXT,
  constraint ck_lingoexpmodels_access check ( access in ('PRIVATE','GROUP','ALL')),
  constraint pk_lingoexpmodels primary key (lingoexpmodelid)
);
create sequence lingoexpmodels_seq;

create table participantfeedback (
  id                            integer not null,
  workerid                      varchar(255),
  expid                         varchar(255),
  feedback                      varchar(255),
  constraint pk_participantfeedback primary key (id)
);
create sequence participantfeedback_seq;

create table participantstatistics (
  id                            integer not null,
  workerid                      varchar(255),
  origin                        varchar(255),
  expid                         varchar(255),
  statistics                    TEXT,
  constraint pk_participantstatistics primary key (id)
);
create sequence participantstatistics_seq;

create table questions (
  dtype                         varchar(100) not null,
  questionid                    integer not null,
  lingoexpmodelid               integer not null,
  availability                  integer default 1 not null,
  disabled                      boolean default false not null,
  sublist                       varchar(255) default '',
  experimenttype                varchar(100),
  data                          json,
  constraint pk_questions primary key (questionid)
);
create sequence questions_seq;

create table results (
  id                            integer not null,
  experimenttype                varchar(100) not null,
  assignmentid                  varchar(255) default 'NOT AVAILABLE',
  hitid                         varchar(255) default 'NOT AVAILABLE',
  workerid                      varchar(255) default 'NOT AVAILABLE',
  origin                        varchar(255) default 'NOT AVAILABLE',
  timestamp                     timestamp default now(),
  partid                        integer default -1,
  questionid                    integer default -1,
  answer                        json,
  constraint pk_results primary key (id)
);
create sequence results_seq;

create table lingoturkusers (
  username                      varchar(255) not null,
  hash                          varchar(255) not null,
  token                         varchar(255) not null,
  expirydate                    timestamp default now() not null,
  lastlogin                     timestamp default now() not null,
  constraint pk_lingoturkusers primary key (username)
);

create table workers (
  workerid                      varchar(255) not null,
  banned                        boolean default false not null,
  constraint pk_workers primary key (workerid)
);
create sequence workers_seq;


# --- !Downs

drop table if exists groups cascade;
drop sequence if exists groups_seq;

drop table if exists lingoexpmodels cascade;
drop sequence if exists lingoexpmodels_seq;

drop table if exists participantfeedback cascade;
drop sequence if exists participantfeedback_seq;

drop table if exists participantstatistics cascade;
drop sequence if exists participantstatistics_seq;

drop table if exists questions cascade;
drop sequence if exists questions_seq;

drop table if exists results cascade;
drop sequence if exists results_seq;

drop table if exists lingoturkusers cascade;

drop table if exists workers cascade;
drop sequence if exists workers_seq;


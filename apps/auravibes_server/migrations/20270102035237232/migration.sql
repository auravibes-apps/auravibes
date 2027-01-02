BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "cloud_provider_consent_state" (
    "id" bigserial PRIMARY KEY,
    "workspaceId" bigint NOT NULL,
    "userId" text NOT NULL,
    "version" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "cloud_provider_consent_state_identity_idx" ON "cloud_provider_consent_state" USING btree ("workspaceId", "userId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "cloud_provider_grant" (
    "id" bigserial PRIMARY KEY,
    "workspaceId" bigint NOT NULL,
    "userId" text NOT NULL,
    "routeRevision" text NOT NULL,
    "scopeRevision" text NOT NULL,
    "recipient" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL,
    "revokedAt" timestamp without time zone
);

-- Indexes
CREATE INDEX "cloud_provider_grant_user_idx" ON "cloud_provider_grant" USING btree ("workspaceId", "userId", "revokedAt");

--
-- ACTION ALTER TABLE
--
ALTER TABLE "conversation_job" ADD COLUMN "providerGrantId" bigint;
ALTER TABLE "conversation_job" ADD COLUMN "sharingConsentRequired" boolean NOT NULL DEFAULT false;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "conversation_message" ADD COLUMN "providerGrantId" bigint;
ALTER TABLE "conversation_message" ADD COLUMN "sharingConsentRequired" boolean NOT NULL DEFAULT false;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "conversation_turn" ADD COLUMN "providerGrantId" bigint;
ALTER TABLE "conversation_turn" ADD COLUMN "sharingConsentRequired" boolean NOT NULL DEFAULT false;
ALTER TABLE "conversation_turn" ADD COLUMN "additionalProviderGrantIds" json;
ALTER TABLE "conversation_turn" ADD COLUMN "additionalSharingConsentRequired" boolean NOT NULL DEFAULT false;
--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "cloud_provider_consent_state"
    ADD CONSTRAINT "cloud_provider_consent_state_fk_0"
    FOREIGN KEY("workspaceId")
    REFERENCES "cloud_workspace"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "cloud_provider_grant"
    ADD CONSTRAINT "cloud_provider_grant_fk_0"
    FOREIGN KEY("workspaceId")
    REFERENCES "cloud_workspace"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR auravibes
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('auravibes', '20270102035237232', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20270102035237232', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();


COMMIT;

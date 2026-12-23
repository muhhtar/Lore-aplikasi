-- Lore - Database Schema (MySQL 8)
-- Jalankan: mysql -u root < database/schema.sql
-- Atau: npm run db:init

CREATE DATABASE IF NOT EXISTS lore_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE lore_db;

-- ── Users ───────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id            CHAR(36)      PRIMARY KEY,
  email         VARCHAR(255)  NOT NULL UNIQUE,
  password_hash VARCHAR(255)  NOT NULL,
  display_name  VARCHAR(120)  NULL,
  avatar_url    VARCHAR(512)  NULL,
  created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ── User settings (satu dokumen per user) ───────────────────
CREATE TABLE IF NOT EXISTS user_settings (
  user_id                    CHAR(36)     PRIMARY KEY,
  reminder_enabled           BOOLEAN      NOT NULL DEFAULT TRUE,
  reminder_time              TIME         NOT NULL DEFAULT '20:00:00',
  biometric_enabled          BOOLEAN      NOT NULL DEFAULT FALSE,
  theme_mode                 ENUM('system','light','dark') NOT NULL DEFAULT 'system',
  favorite_illustration_style VARCHAR(64) NULL,
  daily_illustration_used    INT          NOT NULL DEFAULT 0,
  daily_illustration_limit   INT          NOT NULL DEFAULT 5,
  CONSTRAINT fk_settings_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Memories ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS memories (
  id                 CHAR(36)     PRIMARY KEY,
  user_id            CHAR(36)     NOT NULL,
  title              VARCHAR(255) NOT NULL,
  content            TEXT         NOT NULL,
  audio_url          VARCHAR(512) NULL,
  audio_duration_sec INT          NULL,
  memory_date        DATE         NOT NULL,
  is_approximate     BOOLEAN      NOT NULL DEFAULT FALSE,
  mood               ENUM('nasihat','liburan','lucu','hangat','haru','rindu')
                     NOT NULL DEFAULT 'hangat',
  image_source       ENUM('foto_asli','ilustrasi_ai')
                     NOT NULL DEFAULT 'foto_asli',
  image_url          VARCHAR(512) NULL,
  place              VARCHAR(255) NULL,
  is_draft           BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at         TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_memories_user_date (user_id, memory_date DESC),
  CONSTRAINT fk_memories_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Albums ──────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS albums (
  id           CHAR(36)     PRIMARY KEY,
  user_id      CHAR(36)     NOT NULL,
  name         VARCHAR(120) NOT NULL,
  cover_url    VARCHAR(512) NULL,
  memory_count INT          NOT NULL DEFAULT 0,
  INDEX idx_albums_user (user_id),
  CONSTRAINT fk_albums_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── People ──────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS people (
  id           CHAR(36)     PRIMARY KEY,
  user_id      CHAR(36)     NOT NULL,
  name         VARCHAR(120) NOT NULL,
  avatar_url   VARCHAR(512) NULL,
  memory_count INT          NOT NULL DEFAULT 0,
  INDEX idx_people_user (user_id),
  CONSTRAINT fk_people_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Time capsules ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS capsules (
  id          CHAR(36)     PRIMARY KEY,
  user_id     CHAR(36)     NOT NULL,
  title       VARCHAR(255) NOT NULL,
  open_date   DATETIME     NOT NULL,
  is_locked   BOOLEAN      NOT NULL DEFAULT TRUE,
  letter_text TEXT         NULL,
  INDEX idx_capsules_user_open (user_id, open_date),
  CONSTRAINT fk_capsules_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ── Pivot: memory ↔ people ──────────────────────────────────
CREATE TABLE IF NOT EXISTS memory_people (
  memory_id CHAR(36) NOT NULL,
  person_id CHAR(36) NOT NULL,
  PRIMARY KEY (memory_id, person_id),
  CONSTRAINT fk_mp_memory FOREIGN KEY (memory_id)
    REFERENCES memories(id) ON DELETE CASCADE,
  CONSTRAINT fk_mp_person FOREIGN KEY (person_id)
    REFERENCES people(id) ON DELETE CASCADE
);

-- ── Pivot: memory ↔ albums ──────────────────────────────────
CREATE TABLE IF NOT EXISTS memory_albums (
  memory_id CHAR(36) NOT NULL,
  album_id  CHAR(36) NOT NULL,
  PRIMARY KEY (memory_id, album_id),
  CONSTRAINT fk_ma_memory FOREIGN KEY (memory_id)
    REFERENCES memories(id) ON DELETE CASCADE,
  CONSTRAINT fk_ma_album  FOREIGN KEY (album_id)
    REFERENCES albums(id) ON DELETE CASCADE
);

-- ── Pivot: capsule ↔ memories ───────────────────────────────
CREATE TABLE IF NOT EXISTS capsule_memories (
  capsule_id CHAR(36) NOT NULL,
  memory_id  CHAR(36) NOT NULL,
  PRIMARY KEY (capsule_id, memory_id),
  CONSTRAINT fk_cm_capsule FOREIGN KEY (capsule_id)
    REFERENCES capsules(id) ON DELETE CASCADE,
  CONSTRAINT fk_cm_memory  FOREIGN KEY (memory_id)
    REFERENCES memories(id) ON DELETE CASCADE
);

-- ── Pertemanan (mutualan) ───────────────────────────────────
-- Satu baris per pasangan. `requester_id` = pengirim permintaan.
CREATE TABLE IF NOT EXISTS friendships (
  id           CHAR(36) PRIMARY KEY,
  requester_id CHAR(36) NOT NULL,
  addressee_id CHAR(36) NOT NULL,
  status       ENUM('pending','accepted','rejected')
               NOT NULL DEFAULT 'pending',
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
               ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_friendship_pair (requester_id, addressee_id),
  INDEX idx_friendship_addressee (addressee_id, status),
  CONSTRAINT fk_friend_requester FOREIGN KEY (requester_id)
    REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_friend_addressee FOREIGN KEY (addressee_id)
    REFERENCES users(id) ON DELETE CASCADE
);

-- ── Cerita yang dibagikan ke teman ──────────────────────────
CREATE TABLE IF NOT EXISTS shared_stories (
  id         CHAR(36)     PRIMARY KEY,
  user_id    CHAR(36)     NOT NULL,
  body       TEXT         NOT NULL,
  image_url  VARCHAR(512) NULL,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_stories_user_created (user_id, created_at DESC),
  CONSTRAINT fk_story_user FOREIGN KEY (user_id)
    REFERENCES users(id) ON DELETE CASCADE
);

-- ── Suka pada cerita (satu per user per cerita) ─────────────
CREATE TABLE IF NOT EXISTS story_likes (
  story_id   CHAR(36) NOT NULL,
  user_id    CHAR(36) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (story_id, user_id),
  CONSTRAINT fk_like_story FOREIGN KEY (story_id)
    REFERENCES shared_stories(id) ON DELETE CASCADE,
  CONSTRAINT fk_like_user FOREIGN KEY (user_id)
    REFERENCES users(id) ON DELETE CASCADE
);

-- ── Komentar pada cerita ────────────────────────────────────
CREATE TABLE IF NOT EXISTS story_comments (
  id         CHAR(36)  PRIMARY KEY,
  story_id   CHAR(36)  NOT NULL,
  user_id    CHAR(36)  NOT NULL,
  body       TEXT      NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_comments_story (story_id, created_at),
  CONSTRAINT fk_comment_story FOREIGN KEY (story_id)
    REFERENCES shared_stories(id) ON DELETE CASCADE,
  CONSTRAINT fk_comment_user FOREIGN KEY (user_id)
    REFERENCES users(id) ON DELETE CASCADE
);

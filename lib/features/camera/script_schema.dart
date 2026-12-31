// The SQL for the local database, kept apart so it is easy to read and test.

const createVideos =
    'CREATE TABLE videos (video_id TEXT PRIMARY KEY, title TEXT NOT NULL)';

const createScripts =
    'CREATE TABLE scripts ('
    'script_id TEXT PRIMARY KEY, '
    'video_id TEXT NOT NULL REFERENCES videos(video_id) ON DELETE CASCADE, '
    'content TEXT NOT NULL)';

/// Version 1 had only scripts. This keeps them, inside one video.
/// Run in order, inside a transaction.
const upgradeFromV1 = [
  'ALTER TABLE scripts RENAME TO scripts_v1',
  createVideos,
  createScripts,
  "INSERT INTO videos (video_id, title) "
      "SELECT 'video_1', 'My first video' "
      "WHERE EXISTS (SELECT 1 FROM scripts_v1)",
  "INSERT INTO scripts (script_id, video_id, content) "
      "SELECT script_id, 'video_1', content FROM scripts_v1 ORDER BY rowid",
  'DROP TABLE scripts_v1',
];

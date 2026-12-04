# ETL For Vocab Scroller
This directory contains the ETL (Extract, Transform, Load) scripts for the Vocab Scroller application. The ETL process is responsible for extracting data from various sources, transforming it into a suitable format, and loading it into the application's database.

## Datanase Format
The database used by the Vocab Scroller application is a SQLite database. 

```mermaid
erDiagram
  SENTENCE {
    int id PK
    int difficulty
    string topic
    string sentence
    string latin
    string translation
    string audio_file
  }
  WORD {
    int id PK
    int sentence_id FK
    int word_index
    string word
    string latin
    string translation
  }
  SENTENCE ||--o{ WORD : contains
```

Also create these indexes for better performance:
```sql
CREATE INDEX idx_sentence_difficulty ON SENTENCE(difficulty);
CREATE INDEX idx_word_sentence_id ON WORD(sentence_id);
```

## Files in Cloudflare R2 Bucket
The following files are stored in the Cloudflare R2 bucket for the Vocab Scroller application:
- `schema.json.zst`: This file contains the schema of which zip files contains which audio file
- `files.txt`: This file contains the list of all files in the R2 bucket
- `zip_files`: Multiple zip files containing audio files for the vocabulary words. Each zip file is named using a hash of its contents to ensure uniqueness and integrity.
- `database_file`: The SQLite database file containing the vocabulary data. It is also named using a hash of its contents for the same reasons as the zip files.

- `courses.txt`: Place this file in the root of the R2 bucket. It contains the course name and the path to the corresponding zip file in the bucket. The format is as follows:
```
Course Name|Path to Zip File
```

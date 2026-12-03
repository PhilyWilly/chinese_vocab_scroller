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
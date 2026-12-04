# Local Storage Architecture

The local storage is a small json file that contains information about the app's state.

## Schema 

The schema of the local storage is as follows:

```json
{
    "version": 1,
    "files": {
        "1234.db": {
            "progress": "completed", /* 
            Progress can be:
            - "not_expected"
            - "pending"
            - "downloading"
            - "completed"
            - "failed" 
            - "deleted"
            */
        }
    }
}

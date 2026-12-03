import os
from pathlib import Path
from botocore.exceptions import ClientError
import boto3
from dotenv import load_dotenv

load_dotenv()

ACCOUNT_ID = os.environ["R2_ACCOUNT_ID"]
ACCESS_KEY_ID = os.environ["R2_ACCESS_KEY_ID"]
SECRET_ACCESS_KEY = os.environ["R2_SECRET_ACCESS_KEY"]
BUCKET_NAME = "vocab-data"
BUCKET_FOLDER = "chinese/no7z"
LOCAL_DIR = Path("./etl/chinese/no7z/data/output")


def object_exists(s3_client, bucket_name: str, object_key: str) -> bool:
    try:
        s3_client.head_object(Bucket=bucket_name, Key=object_key)
        return True
    except ClientError as exc:
        code = exc.response.get("Error", {}).get("Code", "")
        if code in ("404", "NoSuchKey", "NotFound"):
            return False
        raise

def upload_to_cloudflare():
    s3 = boto3.client(
        "s3",
        endpoint_url=f"https://{ACCOUNT_ID}.r2.cloudflarestorage.com",
        aws_access_key_id=ACCESS_KEY_ID,
        aws_secret_access_key=SECRET_ACCESS_KEY,
        region_name="auto",
    )

    for file_path in LOCAL_DIR.rglob("*"):
        if file_path.is_file():
            object_key = file_path.relative_to(LOCAL_DIR).as_posix()
            object_key = f"{BUCKET_FOLDER}/{object_key}"
            if object_exists(s3, BUCKET_NAME, object_key):
                print(f"Skipped (already exists): {object_key}")
                continue
            s3.upload_file(str(file_path), BUCKET_NAME, object_key)
            print(f"Uploaded: {object_key}")

if __name__ == "__main__":
    upload_to_cloudflare()
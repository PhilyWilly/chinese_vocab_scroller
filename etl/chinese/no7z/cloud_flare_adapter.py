import mimetypes
import os
from pathlib import Path
import re
from botocore.exceptions import ClientError
from botocore.config import Config
import boto3
from dotenv import load_dotenv

load_dotenv()

ACCOUNT_ID = os.environ["R2_ACCOUNT_ID"]
ACCESS_KEY_ID = os.environ["R2_ACCESS_KEY_ID"]
SECRET_ACCESS_KEY = os.environ["R2_SECRET_ACCESS_KEY"]
BUCKET_NAME = "vocab-data"
BUCKET_FOLDER = "chinese/no7z"
LOCAL_DIR = Path("./etl/chinese/no7z/data/output")

CACHE_IMMUTABLE = "public, max-age=31536000, immutable"
CACHE_SHORT = "public, max-age=60"
HASHED_NAME = re.compile(r"^[0-9a-f]{64}\.[a-z0-9]+$")

def is_hashed_name(file_name: str) -> bool:
    return bool(HASHED_NAME.match(file_name))

def cache_control_for(file_name: str) -> str:
    # Only content-hashed names may be cached forever.
    return CACHE_IMMUTABLE if is_hashed_name(file_name) else CACHE_SHORT


def content_type_for(file_name: str) -> str:
    return mimetypes.guess_type(file_name)[0] or "application/octet-stream"


def get_head(s3, key: str):
    try:
        return s3.head_object(Bucket=BUCKET_NAME, Key=key)
    except ClientError as exc:
        code = exc.response.get("Error", {}).get("Code", "")
        if code in ("404", "NoSuchKey", "NotFound"):
            return None
        raise

def delete_leftovers(s3, keep_keys: set[str]):
    if not keep_keys:
        print("Nothing was uploaded or kept, refusing to delete anything.")
        return

    # Trailing slash: only touch this folder, not e.g. "chinese/no7z-other/"
    prefix = f"{BUCKET_FOLDER}/"
    to_delete = []
    paginator = s3.get_paginator("list_objects_v2")
    for page in paginator.paginate(Bucket=BUCKET_NAME, Prefix=prefix):
        for obj in page.get("Contents", []):
            if obj["Key"] not in keep_keys:
                to_delete.append(obj["Key"])

    if not to_delete:
        return

    if len(to_delete) < 20:
        for key in to_delete:
            print(f"Deleting: {key}")
            s3.delete_object(Bucket=BUCKET_NAME, Key=key)
    else:
        print(f"Deleting {len(to_delete)} leftover objects in batches of 1000...")
        for i in range(0, len(to_delete), 1000):
            batch = to_delete[i : i + 1000]
            s3.delete_objects(
                Bucket=BUCKET_NAME,
                Delete={"Objects": [{"Key": k} for k in batch], "Quiet": True},
            )
    print(f"Deleted {len(to_delete)} leftover object(s).")

def upload_to_cloudflare():
    s3 = boto3.client(
        "s3",
        endpoint_url=f"https://{ACCOUNT_ID}.r2.cloudflarestorage.com",
        aws_access_key_id=ACCESS_KEY_ID,
        aws_secret_access_key=SECRET_ACCESS_KEY,
        region_name="auto",
        config=Config(
            request_checksum_calculation="when_required",
            response_checksum_validation="when_required",
        ),
    )

    keep_keys: set[str] = set()

    for file_path in LOCAL_DIR.rglob("*"):
        if not file_path.is_file():
            continue

        key = f"{BUCKET_FOLDER}/{file_path.relative_to(LOCAL_DIR).as_posix()}"
        keep_keys.add(key)
        cache_control = cache_control_for(file_path.name)
        content_type = content_type_for(file_path.name)

        head = get_head(s3, key)
        meta_data = not is_hashed_name(file_path.name)

        if meta_data or head is None:
            s3.upload_file(
                str(file_path), 
                BUCKET_NAME, 
                key,
                ExtraArgs={
                    "CacheControl": cache_control,
                    "ContentType": content_type
                }
            )
            print(f"Uploaded: {key}")
        elif head.get("CacheControl") != cache_control:
            # Already there, but without (or with the wrong) header:
            # copy the object onto itself and replace the metadata.
            s3.copy_object(
                Bucket=BUCKET_NAME,
                Key=key,
                CopySource={"Bucket": BUCKET_NAME, "Key": key},
                MetadataDirective="REPLACE",
                CacheControl=cache_control,
                ContentType=head.get("ContentType") or content_type,
            )
            print(f"Updated cache header: {key}")
        else:
            print(f"Skipped (already exists): {key}")

    delete_leftovers(s3, keep_keys)

if __name__ == "__main__":
    upload_to_cloudflare()
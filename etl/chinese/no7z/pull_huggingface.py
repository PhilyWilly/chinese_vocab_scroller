from pathlib import Path
from huggingface_hub import HfApi, snapshot_download

repo_id = "no7z/hsk-sentences-audio"
target_dir = Path("./etl/chinese/no7z/data/input")
repo_type = "dataset"  # "model", "dataset", or "space"
sha_file = target_dir / ".commit_sha"

def download_hsk_sentences_audio():
    api = HfApi()
    remote_sha = api.repo_info(repo_id=repo_id, repo_type=repo_type).sha
    local_sha = sha_file.read_text().strip() if sha_file.exists() else None

    if local_sha == remote_sha:
        print("Local model is up to date. No download needed.")
        return

    print("Local model is out of date. Downloading...")
    local_dir = snapshot_download(
        repo_id=repo_id,
        repo_type=repo_type,  # "model", "dataset", or "space"
        local_dir=target_dir,
    )
    print("Ready at:", local_dir)

if __name__ == "__main__":
    download_hsk_sentences_audio()
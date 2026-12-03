from cloud_flare_adapter import upload_to_cloudflare
from converter import convert_all
from pull_huggingface import download_hsk_sentences_audio


def main():
    print("Starting HSK ETL process...")
    download_hsk_sentences_audio()
    convert_all()
    upload_to_cloudflare()
    print("HSK ETL process completed.")

if __name__ == "__main__":
    main()
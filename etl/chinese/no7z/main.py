from etl.chinese.no7z.converter import convert_all
from etl.chinese.no7z.pull_huggingface import download_hsk_sentences_audio


def main():
    print("Starting HSK ETL process...")
    download_hsk_sentences_audio()
    convert_all()
    upload_to_cloudflare()
    print("HSK ETL process completed.")

if __name__ == "__main__":
    main()
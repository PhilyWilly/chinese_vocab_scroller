# Chinese Vocab Scroller

This is a Flutter application that allows users to scroll through a list of Chinese vocabulary words. The app is designed to help users learn and practice their Chinese language skills by providing an interactive and engaging way to review vocabulary.


## Features

- Scroll through a list of Chinese vocabulary words
- View the English translation of each word


## Installation

To install and run the application, follow these steps:
1. Ensure you have Flutter installed on your machine. You can follow the installation guide [here](https://docs.flutter.dev/get-started/install).
2. Clone this repository to your local machine using the following command:
   ```
   git clone https://github.com/PhilyWilly/chinese_vocab_scroller.git
    ```
3. Navigate to the project directory:
   ```
   cd chinese_vocab_scroller
   ```
4. Get the dependencies:
   ```
   flutter pub get
   ```
5. Run the application:
   ```
   flutter run
   ```

## Dataset


Table has 9931 rows and 17 columns.
Column: id, Type: BinaryColumn
Column: hsk_level, Type: Int64Column
Column: topic, Type: BinaryColumn
Column: sentence_type, Type: BinaryColumn
Column: chinese, Type: BinaryColumn
Column: traditional, Type: BinaryColumn
Column: pinyin, Type: BinaryColumn
Column: pinyin_numbered, Type: BinaryColumn
Column: translation, Type: StructColumn
Column: tokens, Type: ListColumn
Column: grammar_points, Type: ListColumn
Column: grammar_tags, Type: ListColumn
Column: audio, Type: StructColumn
Column: audio_meta, Type: StructColumn
Column: exam_vocab_level_2025, Type: Int64Column
Column: audio_normal, Type: BinaryColumn
Column: audio_slow, Type: BinaryColumn


## Usage of AI
This project was created with the assistance of AI tools, including Claude. The AI was used to help generate code snippets, provide suggestions, and assist with problem-solving during the development process. While AI tools were utilized, the final implementation and decision-making were carried out by the developer. The AI's contributions were guided and reviewed to ensure the quality and accuracy of the code.

## TODO
- [x] Add Metadata to each curse like download size, difficulty name, emoji, etc.
- [x] Initial screen should guide user to select course.
- [ ] Don't auto read when missed scroll.
- [ ] Make missed scrolls harder.
- [ ] Make an indicator how much percent the download finished already.
- [ ] Try to play audio again after fail.
- [ ] When overlay open of translation single word and user presses anywhere else, the overlay should close.


## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details

/// The words of a command's argument string, empty ones dropped.
List<String> wordsOf(String args) =>
    args.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

/// 故事與旅程的時間上傳時沒帶時區，從雲端拿回來會是「數字對、但標成 UTC」。
/// 照數字當本地時間讀，才能跟手機上的時間排在一起、比先後，不會差八小時。
DateTime wallClock(DateTime time) => time.isUtc
    ? DateTime(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute,
        time.second,
        time.millisecond,
        time.microsecond,
      )
    : time;

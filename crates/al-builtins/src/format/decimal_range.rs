//! The text of the range error of a Decimal (`format::decimal_range_error`) under each global language. Entry point:
//! [`range_error_message`].
//!
//! The pinned corpus shows the English text under 1033. BC translates it: the texts of the other languages, and English under
//! 1025, 1027 and 1037, are assumption `decimal-field-write-range`. Any other language keeps main's English text, not measured.
//! `Format` of a value of 1,000,000,000,000,000 or more carries no mark under a language with the English text.

/// Whether the pinned corpus shows the text under the global language `language`.
pub(crate) fn pinned(language: i32) -> bool {
    language == 1033
}

/// Whether the text under the global language `language` is not the English one.
pub(crate) fn translated(language: i32) -> bool {
    around(language) != around(1033)
}

/// The message for the value shown as `shown`.
pub(crate) fn range_error_message(shown: &str, language: i32) -> String {
    let (before, after) = around(language);
    format!("{before}{shown}{after}")
}

/// The text before and after the value.
fn around(language: i32) -> (&'static str, &'static str) {
    match language {
        1026 => (
            "Стойността на параметъра Decimal  е извън допустимия диапазон. Текущата стойност е: ",
            ". Допустимият диапазон е: от -999,999,999,999,999.99 до 999,999,999,999,999.99.",
        ),
        1028 => (
            "Decimal 參數  的值超出允許的範圍。目前值為: ",
            "。允許的範圍: 從 -999,999,999,999,999.99 到 999,999,999,999,999.99。",
        ),
        1029 => (
            "Hodnota Decimal parametru  leží mimo definovaný interval. Aktuální hodnota je: ",
            ". Definovaný interval je: od -999,999,999,999,999.99 do 999,999,999,999,999.99.",
        ),
        1030 => (
            "Værdien af Decimal-parameteren  er ikke inden for det tilladte interval. Den aktuelle værdi er: ",
            ". Det tilladte interval er: Fra -999,999,999,999,999.99 til 999,999,999,999,999.99.",
        ),
        1031 => (
            "Der Wert des Decimal-Parameters  liegt außerhalb des zulässigen Bereichs. Der aktuelle Wert ist: ",
            ". Der zulässige Bereich ist: -999,999,999,999,999.99 bis 999,999,999,999,999.99.",
        ),
        1032 => (
            "Η τιμή Decimal παραμέτρου  δεν εμπίπτει στο επιτρεπόμενο εύρος. Η τρέχουσα τιμή είναι: ",
            ". Το επιτρεπόμενο εύρος είναι: από -999,999,999,999,999.99 έως 999,999,999,999,999.99.",
        ),
        1034 => (
            "El valor del parámetro  de Decimal está fuera del intervalo permitido. El valor actual es: ",
            ". El intervalo permitido es: de -999,999,999,999,999.99 a 999,999,999,999,999.99.",
        ),
        1035 => (
            "Kohteen Decimal parametrin  arvo on sallitun alueen ulkopuolella. Nykyinen arvo on ",
            ". Sallittu arvoalue on -999,999,999,999,999.99 - 999,999,999,999,999.99.",
        ),
        1036 => (
            "La valeur du paramètre Decimal  se situe en dehors de l'intervalle autorisé. La valeur actuelle est : ",
            ". L'intervalle autorisé est : de -999,999,999,999,999.99 à 999,999,999,999,999.99.",
        ),
        1038 => (
            "A(z) Decimal paraméter  értéke kívül esik a megengedett tartományon. A jelenlegi érték: ",
            ". A megengedett tartomány: -999,999,999,999,999.99–999,999,999,999,999.99.",
        ),
        1039 => (
            "Gildi færibreytunnar Decimal, , er utan leyfilegs sviðs. Núverandi gildi er: ",
            ". Leyfilegt gildi er: frá -999,999,999,999,999.99 til 999,999,999,999,999.99.",
        ),
        1040 => (
            "Il valore  del parametro Decimal non è compreso nell'intervallo consentito. Valore corrente: ",
            ". Intervallo consentito: da -999,999,999,999,999.99 a 999,999,999,999,999.99.",
        ),
        1041 => (
            "Decimal パラメーター  の値が許容範囲外です。現在の値は ",
            " です。許容範囲は -999,999,999,999,999.99 から 999,999,999,999,999.99 までです。",
        ),
        1042 => (
            "Decimal 매개 변수 의 값은 허용된 범위를 벗어났습니다. 현재 값은 ",
            "입니다. 허용된 범위는 -999,999,999,999,999.99에서 999,999,999,999,999.99까지입니다.",
        ),
        1043 => (
            "De waarde van Decimal parameter  valt buiten het toegestane bereik. De huidige waarde is: ",
            ". Het toegestane bereik is: van -999,999,999,999,999.99 tot 999,999,999,999,999.99.",
        ),
        1044 => (
            "Verdien for Decimal-parameteren  er utenfor det tillatte området. Gjeldende verdi er ",
            ". Det tillatte området er fra -999,999,999,999,999.99 til 999,999,999,999,999.99.",
        ),
        1045 => (
            "Wartość Decimal parametru  znajduje się poza dozwolonym zakresem. Bieżąca wartość: ",
            ". Dozwolony zakres: od -999,999,999,999,999.99 do 999,999,999,999,999.99.",
        ),
        1046 => (
            "O valor  do parâmetro Decimal está fora do intervalo permitido. O valor atual é ",
            ". O intervalo permitido é: de -999,999,999,999,999.99 a 999,999,999,999,999.99.",
        ),
        1048 => (
            "Valoarea  a parametrului Decimal este în afara intervalului permis. Valoarea curentă este: ",
            ". Intervalul permis este: între -999,999,999,999,999.99 și 999,999,999,999,999.99.",
        ),
        1049 => (
            "Значение Decimal параметра  вне разрешенного диапазона. Текущее значение: ",
            ". Разрешенный диапазон: от -999,999,999,999,999.99 до 999,999,999,999,999.99.",
        ),
        1050 => (
            "Vrijednost Decimal za parametar  nalazi se izvan dopuštenog raspona. Trenutna vrijednost je: ",
            ". Dopušteni raspon je: od -999,999,999,999,999.99 do 999,999,999,999,999.99.",
        ),
        1051 => (
            "Hodnota parametra Decimal  je mimo povoleného rozsahu. Aktuálna hodnota je: ",
            ". Povolený rozsah je od -999,999,999,999,999.99 do 999,999,999,999,999.99.",
        ),
        1053 => (
            "Värdet för Decimal-parametern  ligger utanför det tillåtna intervallet. Det aktuella värdet är ",
            ". Det tillåtna intervallet är: från -999,999,999,999,999.99 till 999,999,999,999,999.99.",
        ),
        1054 => (
            "ค่าของพารามิเตอร์ Decimal จำนวน  รายการอยู่นอกช่วงที่อนุญาต ค่าปัจจุบันคือ: ",
            " ช่วงที่อนุญาตคือ: ตั้งแต่ -999,999,999,999,999.99 ถึง 999,999,999,999,999.99",
        ),
        1055 => (
            "Decimal parametresi  değeri izin verilen aralığın dışında. Geçerli değer: ",
            ". İzin verilen aralık: -999,999,999,999,999.99 ile 999,999,999,999,999.99 arasında.",
        ),
        _ => (
            "The value of Decimal parameter  is outside of the permitted range. The current value is: ",
            ". The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99.",
        ),
    }
}

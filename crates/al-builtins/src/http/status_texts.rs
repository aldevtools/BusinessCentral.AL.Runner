//! The two texts of a mocked HTTP status that BC refuses (`messages.rs::status_refusal`), in every language BC translates them to.

/// The translations: the ids of table Windows Language that share one, the text for a code from 300 to 399 and the text for any
/// other code, `%1` the code. The other 204 of the 248 ids show the English texts. Measured on the two newest majors:
/// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_EveryWindowsLanguage (which ids share a translation),
/// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_OtherLanguages and
/// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_EveryTranslation (the texts).
#[rustfmt::skip]
const TRANSLATIONS: &[(&[i32], &str, &str)] = &[
    (&[1026], "Стойността „%1“ е извън разрешения диапазон за тестови кодове за състояние на HTTP. Кодовете за състояние за пренасочване (3**) не са разрешени.", "Стойността „%1“ не е валиден код за статус на HTTP."),
    (&[1028, 3076], "值「%1」超出了模擬 HTTP 狀態代碼的允許範圍。不允許重新導向 (3**) 狀態碼。", "值「%1」不是有效的 HTTP 狀態代碼。"),
    (&[1029], "Hodnota „%1“ je mimo povolený rozsah pro simulované stavové kódy HTTP. Stavové kódy přesměrování (3**) nejsou povoleny.", "Hodnota „%1“ není platný stavový kód HTTP."),
    (&[1030], "Værdien \"%1\" er uden for det tilladte interval for simulerede HTTP-statuskoder. Omdirigeringsstatuskoder (3**) er ikke tilladt.", "Værdien \"%1\" er ikke en gyldig HTTP-statuskode."),
    (&[1031, 3079], "Der Wert „%1“ liegt außerhalb des zulässigen Bereichs für simulierte HTTP-Statuscodes. Weiterleitungs-Statuscodes (3**) sind nicht zulässig.", "Der Wert „%1“ ist kein zulässiger HTTP-Statuscode."),
    (&[1032], "Η τιμή '%1' είναι εκτός του επιτρεπόμενου εύρους για εικονικούς κωδικούς κατάστασης HTTP. Δεν επιτρέπονται κωδικοί κατάστασης ανακατεύθυνσης (3**).", "Η τιμή '%1' δεν είναι έγκυρος κωδικός κατάστασης HTTP."),
    (&[1034, 2058, 3082], "El valor \"%1\" está fuera del rango permitido para códigos de estado ficticios HTTP. No se permiten códigos de estado de redireccionamiento (3**).", "El valor \"%1\" no es válido para el código de estado HTTP."),
    (&[1035], "Arvo %1 on testattujen HTTP-tilakoodien sallitun alueen ulkopuolella. Uudelleenohjauksen (3**) tilakoodeja ei sallita.", "Arvo %1 ei ole kelvollinen HTTP-tilakoodi."),
    (&[1036, 2060, 4108], "La valeur «\u{a0}%1\u{a0}» est en dehors de la plage autorisée pour les codes de statut HTTP simulés. Les codes de statut de redirection (3**) ne sont pas autorisés.", "La valeur «\u{a0}%1\u{a0}» n’est pas un code statut HTTP valide."),
    (&[1038], "A(z) „%1” érték kívül esik a szimulált HTTP állapotkódok megengedett tartományán. Az átirányítási (3**) állapotkódok nem megengedettek.", "A(z) „%1” érték érvénytelen HTTP állapotkód."),
    (&[1039], "Gildið „%1“ er utan leyfðra marka fyrir hermingu HTTP stöðukóða. Ekki er heimilt að endurvísa (3**) stöðukóðum.", "Gildið „%1“ er ekki gildur HTTP stöðukóði."),
    (&[1040, 2064], "Il valore \"%1\" non è compreso nell'intervallo consentito per i codici di stato fittizi HTTP. I codici di stato di reindirizzamento (3**) non sono consentiti.", "Il valore \"%1\" non è un codice di stato HTTP valido."),
    (&[1041], "値 '%1' は疑似 HTTP 状態コードの許可された範囲外です。リダイレクト (3**) 状態コードは許可されていません。", "値 '%1' は有効な HTTP 状態コードではありません。"),
    (&[1042], "'%1' 값은 모의된 HTTP 상태 코드에 허용되는 범위를 벗어납니다. 리디렉션(3**) 상태 코드는 허용되지 않습니다.", "'%1' 값은 유효한 HTTP 상태 코드가 아닙니다."),
    (&[1043, 2067], "De waarde %1 valt buiten het toegestane bereik voor nagebootste HTTP-statuscodes. Omleidingsstatuscodes (3**) zijn niet toegestaan.", "De waarde %1 is geen geldige HTTP-statuscode."),
    (&[1044], "Verdien %1 er utenfor det tillatte området for falske HTTP-statuskoder. Statuskoder for omdirigering (3**) er ikke tillatt.", "Verdien %1 er ikke en gyldig HTTP-statuskode."),
    (&[1045], "Wartość „%1” znajduje się poza dozwolonym zakresem pozorowanych kodów stanu HTTP. Kody stanu przekierowania (3**) są niedozwolone.", "Wartość „%1” nie jest prawidłowym kodem stanu HTTP."),
    (&[1046], "O valor \"%1\" está fora do intervalo permitido para códigos de status HTTP simulados. Os códigos de status de redirecionamento (3**) não são permitidos.", "O valor \"%1\" não é um código de status HTTP válido."),
    (&[1048], "Valoarea „%1” este în afara intervalului permis pentru codurile de stare simulate HTTP. Codurile de stare de redirecționare (3**) nu sunt permise.", "Valoarea „%1” nu este un cod de stare „HTTP” valid."),
    (&[1049], "Значение \"%1\" находится за пределами допустимого диапазона для имитированных кодов состояния HTTP. Коды состояния для перенаправления (3**) не допускаются.", "Значение \"%1\" не является кодом состояния HTTP."),
    (&[1050], "Vrijednost „%1” nalazi se izvan dopuštenog raspona za lažne HTTP šifre stanja. Šifre stanja preusmjeravanja (3**) nisu dopuštene.", "Vrijednost „%1” nije valjana HTTP šifra stanja."),
    (&[1051], "Hodnota %1 je mimo povoleného rozsahu pre falošné kódy stavu HTTP. Kódy stavu presmerovania (3**) nie sú povolené.", "Hodnota %1 nie je platný kód stavu HTTP."),
    (&[1053], "Värdet %1 ligger utanför det tillåtna intervallet för HTTP-statuskoder för testning. Omdirigeringsstatuskoder (3**) tillåts inte.", "Värdet %1 är inte en giltig HTTP-statuskod."),
    (&[1054], "ค่า '%1' อยู่นอกช่วงที่อนุญาตสำหรับรหัสสถานะ HTTP ที่ถูกจำลอง ไม่อนุญาตให้ใช้รหัสสถานะการเปลี่ยนเส้นทาง (3**)", "ค่า '%1' ไม่ใช่รหัสสถานะ HTTP ที่ถูกต้อง"),
    (&[1055], "\"%1\" değeri, sahte HTTP durum kodları için izin verilen aralığın dışında. Yönlendirme (3**) durum kodlarına izin verilmiyor.", "\"%1\" değeri geçerli bir HTTP durum kodu değil."),
    (&[1058], "Значення \"%1\" виходить за межі припустимого діапазону для імітованих кодів стану HTTP. Коди стану переспрямування (3**) не допускаються.", "Значення \"%1\" не припустимий код стану HTTP."),
    (&[1060], "Vrednost »%1« je zunaj dovoljenega obsega za simulirane kode stanja HTTP. Preusmeritvene kode stanja (3**) niso dovoljene.", "Vrednost »%1« ni veljavna koda stanja HTTP."),
    (&[1061], "Väärtus %1 on väljaspool jäljendatud HTTP olekukoodide lubatud vahemikku. Ümbersuunamise (3**) olekukoodid pole lubatud.", "Väärtus %1 ei sobi HTTP olekukoodiks."),
    (&[1062], "Vērtība %1 ir ārpus atļautā diapazona attēlotajiem HTTP statusa kodiem. Novirzīšanas (3**) statusa kodi nav atļauti.", "Vērtība %1 ir nederīgs HTTP statusa kods."),
    (&[1063], "Vertė '%1' nepatenka į leistiną netikrų HTTP būsenos kodų diapazoną. Peradresavimo (3**) būsenos kodai neleidžiami.", "'%1' nėra tinkamas 'HTTP' būsenos kodas."),
    (&[1066], "Giá trị \"%1\" nằm ngoài phạm vi cho phép đối với mã trạng thái bị HTTP mô phỏng. Không được phép chuyển hướng (3**) mã trạng thái.", "Giá trị \"%1\" không phải mã trạng thái HTTP hợp lệ."),
    (&[2052], "值 '%1' 超出了模拟 HTTP 状态代码允许的范围。不允许重定向(3**)状态代码。", "值 '%1' 不是有效的 HTTP 状态代码。"),
    (&[2055], "Der Wert „%1“ liegt ausserhalb des zulässigen Bereichs für simulierte HTTP-Statuscodes. Weiterleitungs-Statuscodes (3**) sind nicht zulässig.", "Der Wert „%1“ ist kein zulässiger HTTP-Statuscode."),
    (&[2070], "O valor \"%1\" está fora do intervalo permitido para códigos de estado HTTP simulados. Não são permitidos códigos de estado de redirecionamento (3**).", "O valor \"%1\" não é um código de estado de HTTP válido."),
    (&[3084], "La valeur «\u{a0}%1\u{a0}» est en dehors de la plage autorisée pour les codes d’état HTTP simulés. Les codes d’état de redirection (3**) ne sont pas autorisés.", "La valeur «\u{a0}%1\u{a0}» n’est pas un code état HTTP valide."),
    (&[9242], "Vrednost „%1“ je izvan dozvoljenog opsega za lažne HTTP šifre statusa. Preusmeravanje (3**) šifri statusa nije dozvoljeno.", "Vrednost „%1“ nije važeća šifra HTTP statusa."),
];

const ENGLISH_REDIRECT: &str = "The value '%1' is outside the allowed range for mocked HTTP status codes. Redirect (3**) status codes are not permitted.";
const ENGLISH_NOT_VALID: &str = "The value '%1' is not a valid HTTP status code.";

fn translation(language: i32) -> Option<(&'static str, &'static str)> {
    let row = TRANSLATIONS.iter().find(|(ids, ..)| ids.contains(&language))?;
    Some((row.1, row.2))
}

/// Whether BC shows the English texts in the session language `language`.
pub(super) fn is_english(language: i32) -> bool {
    translation(language).is_none()
}

/// The text BC refuses the status `n` with in the session language `language`.
pub(super) fn text(language: i32, n: i32) -> String {
    let (redirect, not_valid) = translation(language).unwrap_or((ENGLISH_REDIRECT, ENGLISH_NOT_VALID));
    let text = if (300..=399).contains(&n) { redirect } else { not_valid };
    text.replace("%1", &n.to_string())
}

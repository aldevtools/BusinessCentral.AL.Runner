codeunit 52010 "NB 4A same-app Tests"
{
    Subtype = Test;

    // The caption of the extension field under 1043, from its TableExtension unit when the shape serves it.
    [Test]
    procedure ExtFieldCaptionDutch()
    var
        Sih: Record "Sales Invoice Header";
        Saved: Integer;
        Caption: Text;
    begin
        Saved := GlobalLanguage();
        GlobalLanguage(1043);
        Caption := Sih.FieldCaption("R7144 SIH Payment ID");
        GlobalLanguage(Saved);
        if Caption <> 'Betalings-ID' then
            Error('Caption: %1', Caption);
    end;

    // A test that runs on both binaries, so the app is compared.
    [Test]
    procedure Control()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}

// The TypeConversion of a held Option field assigned into a Text or Code, in the languages with and without a measured
// text (al-runner 11388). Without one the error keeps its code, and only a run that reads the text is refused. Main gave
// the English text there. The refused test is last, so the others do not run after a refused step.
codeunit 91612 "OVR Conversion Refusal"
{
    Subtype = Test;

    [Test]
    procedure UnmeasuredTextNotRead()
    var
        Row: Record "LT DK Row";
        T: Text;
        V: Variant;
    begin
        V := Row.Opt;
        GlobalLanguage(1036);
        asserterror T := V;
        Check(GetLastErrorCode(), 'TypeConversion');
    end;

    [Test]
    procedure MeasuredGermanText()
    var
        Row: Record "LT DK Row";
        T: Text;
        V: Variant;
    begin
        V := Row.Opt;
        GlobalLanguage(1031);
        asserterror T := V;
        Check(GetLastErrorText(), 'Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.NavText-Wert typkonvertiert werden.');
    end;

    [Test]
    procedure UnmeasuredTextRead()
    var
        Row: Record "LT DK Row";
        T: Code[50];
        V: Variant;
    begin
        V := Row.Opt;
        GlobalLanguage(1031);
        asserterror T := V;
        Check(GetLastErrorText(), 'The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavCode value.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;
}

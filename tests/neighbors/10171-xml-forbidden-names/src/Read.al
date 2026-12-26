// Neighbors of runner issue 10171: values read back as the corpus measured. Comparing two texts with half of a surrogate pair is flagged.
codeunit 69982 "XFN Read"
{
    Subtype = Test;

    [Test]
    procedure Half_ElementInnerText()
    var
        El: XmlElement;
        Same: Boolean;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        Same := El.InnerText() = V;
        if not Same then Error('Another value');
    end;

    [Test]
    procedure Half_TextValue()
    var
        Tx: XmlText;
        Same: Boolean;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        Same := Tx.Value() = V;
        if not Same then Error('Another value');
    end;

    [Test]
    procedure Half_ProcessingInstructionData()
    var
        PI: XmlProcessingInstruction;
        S: Text;
        Same: Boolean;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        PI := XmlProcessingInstruction.Create('t', V);
        PI.GetData(S);
        Same := S = V;
        if not Same then Error('Another value');
    end;

    procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;
}

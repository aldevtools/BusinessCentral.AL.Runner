codeunit 63227 "NW This Tests"
{
    Subtype = Test;

    // The tests whose answer main gives too stand first and last: a refused test flags the ones after it.
    local procedure Want(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, want %2', Got, Expected);
    end;

    [Test]
    procedure ThisInATable()
    var
        Row: Record "NW Own";
    begin
        Row."No." := 'T';
        Want(Row.Own(), 'T');
    end;

    [Test]
    procedure ParenthesizedRecord()
    var
        Row: Record "NW Row";
    begin
        with (Row) do
            "No." := 'PA';
        Want(Row."No.", 'PA');
    end;

    [Test]
    procedure BaseRecordVariable()
    var
        P: Page "NW Base Page";
    begin
        Want(P.ViaBaseRecord(), 'BR');
    end;

    [Test]
    procedure ThisGlobalProcedure()
    var
        C: Codeunit "NW This";
    begin
        Want(C.Members(), 'global');
    end;

    [Test]
    procedure ThisLocalProcedureIsNoMember()
    var
        C: Codeunit "NW This";
    begin
        Want(C.LocalProcedureOfThis(), 'caller');
    end;

    [Test]
    procedure ThisGlobalVariableIsNoMember()
    var
        C: Codeunit "NW This";
    begin
        Want(C.GlobalVariableOfThis(), 'caller');
    end;

    [Test]
    procedure ThisInAPage()
    var
        P: Page "NW This Page";
    begin
        Want(Format(P.ViaThis()), '5');
    end;

    [Test]
    procedure CodeunitArrayElement()
    var
        Subs: array[2] of Codeunit "NW Sub";
    begin
        with Subs[2] do
            SetNum(3);
        Want(Format(Subs[2].GetNum()), '3');
    end;

    [Test]
    procedure InterfaceArrayElement()
    var
        Sub: Codeunit "NW Sub";
        Faces: array[2] of Interface "NW IFace";
    begin
        Faces[1] := Sub;
        with Faces[1] do
            Want(Format(Four()), '4');
    end;

    [Test]
    procedure BaseCodeunitVariable()
    var
        P: Page "NW Base Page";
    begin
        Want(Format(P.ViaBaseCodeunit()), '12');
    end;

    [Test]
    procedure ThisPageBuiltin()
    var
        P: Page "NW This Page";
    begin
        Want(P.BuiltinViaThis(), 'set');
    end;

    [Test]
    procedure BaseVariableOfAnotherApp()
    var
        P: Page "NB Page";
    begin
        Want(Format(P.ViaOtherAppVariable()), '6');
    end;

    [Test]
    procedure OverloadsSomeLocal()
    var
        C: Codeunit "NW Over";
    begin
        Want(Format(C.OverloadsViaThis()), '9');
    end;

    [Test]
    procedure LocalProcedureOfAVariable()
    var
        C: Codeunit "NW Over";
    begin
        Want(Format(C.LocalOfAVariable()), '3');
    end;
}

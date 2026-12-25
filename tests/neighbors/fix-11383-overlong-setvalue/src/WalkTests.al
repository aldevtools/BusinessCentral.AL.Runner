// Host moves in steps while a part holds an entry too long for its field ("LT OVN Walk Tests", "LT OVN Dialog Part Tests").

codeunit 78640 "NB OVM Walk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(Rows: Integer)
    var
        H: Record "NB OVM Head";
        L: Record "NB OVM Line";
        N: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to Rows do begin
            H."No." := 'H' + Format(N);
            H.Insert();
            L.Doc := H."No.";
            L.LineNo := 1;
            L.T := 'a' + Format(N);
            L.Insert();
        end;
        Commit();
    end;

    local procedure LenText(): Text
    begin
        exit('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd');
    end;

    local procedure Is(Expected: Text; Got: Text; What: Text)
    begin
        if Got <> Expected then
            Error('%1: <%2> expected <%3>', What, Got, Expected);
    end;

    [Test]
    procedure Card_First_StepsNowhere()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H1');
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        asserterror P.Close();
        Is(LenText(), GetLastErrorText(), 'error at Close');
    end;

    [Test]
    procedure Card_Key3_Refused()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H3');
    end;

    [Test]
    procedure Card_Miss_ThreeRows_Refused()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        Is('No', Format(P.GoToKey('ZZ')), 'found');
    end;

    [Test]
    procedure Card_Miss_TwoRows_Fails()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(2);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        Is('No', Format(P.GoToKey('ZZ')), 'found');
        Is(LenText(), GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure Card_Miss_OneRow_Keeps()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(1);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        Is('No', Format(P.GoToKey('ZZ')), 'found');
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        asserterror P.Close();
        Is(LenText(), GetLastErrorText(), 'error at Close');
    end;

    [Test]
    procedure List_Key3_GoesOn()
    var
        P: TestPage "NB OVM List";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H3');
        Is(LenText(), GetLastErrorText(), 'error after the move');
        Is('H3', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_Miss_Fails()
    var
        P: TestPage "NB OVM List";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        Is('No', Format(P.GoToKey('ZZ')), 'found');
        Is(LenText(), GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_Miss_OneRow_Fails()
    var
        P: TestPage "NB OVM List";
    begin
        Seed(1);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        Is('No', Format(P.GoToKey('ZZ')), 'found');
        Is(LenText(), GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_NextOffLastRow_Fails()
    var
        P: TestPage "NB OVM List";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H3');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Next();
        Is(LenText(), GetLastErrorText(), 'error after the move');
        Is('H3', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure Card_SecondKeyToFirstRow_Silent()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H2');
        ClearLastError();
        P.GoToKey('H1');
        Is('', GetLastErrorText(), 'error after the second move');
        P.Close();
    end;

    [Test]
    procedure Card_FirstAfterFailure_Refused()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Next();
        P.First();
    end;

    [Test]
    procedure List_FindFirstFieldThirdRow_Refused()
    var
        P: TestPage "NB OVM List";
    begin
        Seed(3);
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.FindFirstField(P."No.", 'H3');
    end;

    [Test]
    procedure Dlg_PartEntry_Close()
    var
        D: TestPage "NB OVM Part Dlg";
    begin
        Seed(2);
        D.OpenNew();
        D."No.".SetValue('N1');
        D.Lines.T.SetValue('abcd');
        asserterror D.Close();
        Is(LenText(), GetLastErrorText(), 'error at Close');
    end;
}

page 78641 "NB OVM Part Dlg"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVM Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
        }
    }
}

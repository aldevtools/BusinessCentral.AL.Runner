// A named return value that an `exit(value)` reads, on a Card. After OpenNew it reads Yes. No cell has the insert of a new
// key after OpenEdit and New: there each body keeps main's answer, for which the value starts as No.
page 78684 "Neighbors BE Exit Card"
{
    PageType = Card;
    SourceTable = "Neighbors BE Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean) Ok: Boolean
    var
        S: Codeunit "Neighbors BE State";
    begin
        case S.Mode() of
            'not':
                exit(not Ok);
            'itself':
                exit(Ok);
            'false':
                exit(false);
            'set':
                Ok := false;
        end;
    end;
}

codeunit 78685 "Neighbors BE Card New Row"
{
    Subtype = Test;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    procedure OpenNew_ExitNot()
    var
        P: TestPage "Neighbors BE Exit Card";
    begin
        Start('not');
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        if GetLastErrorCode() <> 'TestValidation' then
            Error('code %1', GetLastErrorCode());
        CheckStored(1, '');
    end;

    [Test]
    procedure OpenNew_ExitItself()
    var
        P: TestPage "Neighbors BE Exit Card";
    begin
        Start('itself');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        CheckStored(1, 'b');
    end;

    [Test]
    procedure OpenEditNew_ExitNot()
    begin
        EditNew('not', 1);
        CheckStored(1, 'b');
    end;

    [Test]
    procedure OpenEditNew_ExitItself()
    begin
        EditNew('itself', 1);
        CheckStored(1, '');
    end;

    [Test]
    procedure OpenEditNew_ExitFalse()
    begin
        EditNew('false', 1);
        CheckStored(1, '');
    end;

    [Test]
    procedure OpenEditNew_NamedFalse()
    begin
        EditNew('set', 1);
        CheckStored(1, '');
    end;

    [Test]
    procedure OpenEditNew_Untouched()
    begin
        EditNew('none', 1);
        CheckStored(1, 'b');
    end;

    [Test]
    procedure OpenEditNewStoredKey_ExitNot()
    begin
        EditNew('not', 2);
        CheckStored(2, 'b');
    end;

    local procedure EditNew(Mode: Text; Id: Integer)
    var
        P: TestPage "Neighbors BE Exit Card";
    begin
        Start(Mode);
        P.OpenEdit();
        P.New();
        P.Id.SetValue(Id);
        P.Name.SetValue('b');
        P.Close();
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        Row.Id := 2;
        Row.Name := 'a';
        Row.Insert();
        S.Init(Mode);
        Commit();
    end;

    // The name of the row, empty when no such row is stored.
    local procedure CheckStored(Id: Integer; Expected: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        if Row.Get(Id) then;
        if Row.Name <> Expected then
            Error('row %1 is "%2"', Id, Row.Name);
    end;
}

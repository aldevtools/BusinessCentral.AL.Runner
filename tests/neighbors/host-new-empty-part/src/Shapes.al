page 54722 "NHE Lines OnlyFind"
{
    PageType = ListPart;
    SourceTable = "NHE Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('p.F:' + Which);
        exit(Rec.Find(Which));
    end;
}

page 54723 "NHE Doc OnlyFind"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines OnlyFind") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54724 "NHE Doc NoLink"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Act") { ApplicationArea = All; }
        }
    }
}

page 54725 "NHE Doc Move"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Act") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54726 "NHE List Move"
{
    PageType = List;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "NHE Lines Act") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

codeunit 54704 "NHE Shape Tests"
{
    [Test]
    procedure StoredHostThenNext()
    var
        P: TestPage "NHE Doc Move";
    begin
        Init();
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Log.Add('|');
        P.Next();
        Stop();
    end;

    [Test]
    procedure ListHostPartAction()
    var
        P: TestPage "NHE List Move";
    begin
        Init();
        P.OpenEdit();
        P.New();
        Log.Add('|');
        P.Lines.Look.Invoke();
        Stop();
    end;

    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NHE Log";

    local procedure Init()
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Log.Reset();
    end;

    local procedure Stop()
    var
        Host: Record "NHE Host";
    begin
        Error('%1 hosts=%2', Log.Take(), Host.Count());
    end;

    [Test]
    procedure OnlyFindPartNew()
    var
        P: TestPage "NHE Doc OnlyFind";
    begin
        Init();
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure NoLinkPartEditRowNew()
    var
        P: TestPage "NHE Doc NoLink";
    begin
        Init();
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure TypedKeyThenNext()
    var
        P: TestPage "NHE Doc Move";
    begin
        Init();
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        Log.Add('|');
        P.Next();
        Log.Add('|');
        P.Lines.Look.Invoke();
        Stop();
    end;
}

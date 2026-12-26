table 78700 "NFL Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78701 "NFL Line"
{
    fields
    {
        field(1; "Head Code"; Code[10])
        {
            trigger OnValidate()
            var
                Head: Record "NFL Head";
                Log: Codeunit "NFL Log";
            begin
                Log.Add('V');
                case Log.Mode() of
                    'error':
                        Error('The link value %1 is refused.', "Head Code");
                    'testfield':
                        TestField(Descr);
                    'fielderror':
                        FieldError("Head Code");
                    'get':
                        Head.Get('NONE');
                end;
            end;
        }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78702 "NFL Quiet Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78705 "NFL Relation Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { TableRelation = "NFL Known Code"; }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 78706 "NFL Known Code"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 78704 "NFL Order Line"
{
    fields
    {
        field(1; Kind; Text[30])
        {
            trigger OnValidate()
            begin
                Descr := 'from kind';
            end;
        }
        field(2; "Head Code"; Code[10])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NFL Log";
            begin
                Log.Add('V');
                if Log.Mode() = 'error' then
                    Error('The link value %1 is refused.', "Head Code");
            end;
        }
        field(3; "Line No."; Integer) { }
        field(4; Descr; Text[30]) { }
    }
    keys { key(PK; Kind, "Head Code", "Line No.") { Clustered = true; } }
}

codeunit 78703 "NFL Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        How: Text;

    procedure Reset(NewMode: Text)
    begin
        Entries := '';
        How := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(How);
    end;

    procedure Add(Line: Text)
    begin
        Entries += Line + ' ';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 78710 "NFL Part"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
        if Log.Mode() = 'save' then
            CurrPage.SaveRecord();
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
        if Log.Mode() = 'update' then
            CurrPage.Update(false);
    end;
}

page 78711 "NFL Quiet Part"
{
    PageType = ListPart;
    SourceTable = "NFL Quiet Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78712 "NFL Checking Part"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
        Rec.TestField(Descr);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78713 "NFL Raising Part"
{
    PageType = ListPart;
    SourceTable = "NFL Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
        Error('The new line is refused.');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78720 "NFL Document"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78721 "NFL Card"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78722 "NFL Navigate"
{
    PageType = NavigatePage;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78723 "NFL Two Parts"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
            part(Quiet; "NFL Quiet Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78724 "NFL Factbox"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78725 "NFL Checking"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Checking Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78726 "NFL Raising"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Raising Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78714 "NFL Order Part"
{
    PageType = ListPart;
    SourceTable = "NFL Order Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW' + Rec.Descr);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78715 "NFL Relation Part"
{
    PageType = ListPart;
    SourceTable = "NFL Relation Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('NEW');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('AGCR');
    end;
}

page 78716 "NFL Relation"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Relation Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78727 "NFL Two Keys"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Order Part")
            {
                SubPageLink = Kind = field(Note), "Head Code" = field("Code");
            }
        }
    }
}

page 78728 "NFL Note Link"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field(Note);
            }
        }
    }
}

page 78729 "NFL Refreshed"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                trigger OnAction()
                var
                    Log: Codeunit "NFL Log";
                begin
                    Log.Add('ACTION');
                    CurrPage.Update(true);
                    CurrPage.Lines.Page.Update(false);
                end;
            }
        }
    }
}

page 78717 "NFL Two Parts Plain"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
            part(Quiet; "NFL Plain Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

page 78718 "NFL Plain Part"
{
    PageType = ListPart;
    SourceTable = "NFL Quiet Line";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }
}

page 78719 "NFL Code Change"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Change)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'code';
                    CurrPage.Update(true);
                end;
            }
        }
    }
}

page 78707 "NFL Provider Card"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
            part(Filters; "NFL Quiet Part")
            {
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code");
            }
        }
    }
}

page 78708 "NFL Provider Document"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
            part(Filters; "NFL Quiet Part")
            {
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code");
            }
        }
    }
}

page 78734 "NFL Card Modify Code"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Note; Rec.Note) { }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('MODIFY');
        exit(true);
    end;
}

page 78732 "NFL Temporary Host"
{
    PageType = Document;
    SourceTable = "NFL Head";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
                field(Note; Rec.Note) { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."Code" := 'H1';
        Rec.Insert();
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NFL Log";
    begin
        Log.Add('MOD');
    end;
}

page 78733 "NFL Runs Page"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { }
            }
            part(Lines; "NFL Part")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(OpenPlain) { RunObject = page "NFL Plain Card"; }
        }
    }
}

page 78735 "NFL Plain Card"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
        }
    }
}

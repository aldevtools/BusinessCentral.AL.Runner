// Stand-ins with the shape of page CEM Doc (corpus:page:"CEM Doc"/OnModifyRecord) and its tables, and pages that differ in one fact.
table 50100 "RL Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "RL Log";
    begin
        Log.Add('T-mod');
    end;
}

table 50101 "RL Line"
{
    fields
    {
        field(1; DocCode; Code[10]) { }
        field(2; LineNo; Integer) { }
        field(3; Qty; Decimal) { }
        field(4; Pieces; Integer) { }
        field(5; Remark; Text[30]) { }
    }

    keys
    {
        key(PK; DocCode, LineNo) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "RL Log";
    begin
        Log.LineModified(Rec);
    end;
}

table 50102 "RL Trace"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50103 "RL Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Kind: Text;

    procedure Set(NewKind: Text)
    begin
        Kind := NewKind;
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
    end;

    procedure Peek(): Text
    begin
        exit(Lines);
    end;

    procedure Query(CloseAction: Action): Boolean
    begin
        Add('Q ' + Format(CloseAction));
        exit(true);
    end;

    procedure Closed()
    begin
        Add('C');
    end;

    procedure LineModified(Line: Record "RL Line")
    var
        Trace: Record "RL Trace";
    begin
        Add('L-mod');
        case Kind of
            'write':
                begin
                    Trace.Id := 1;
                    Trace.Insert();
                end;
            'empty':
                Error('');
            'errorinfo':
                Error(ErrorInfo.Create('line refused'));
            'commit':
                begin
                    Trace.Id := 1;
                    Trace.Insert();
                    Commit();
                end;
            'testfield':
                Line.TestField(Remark);
            'applicationarea':
                ApplicationArea('#RL');
            'storage':
                IsolatedStorage.Set('rl', 'v');
            'lock':
                Trace.LockTable();
            'emptydelete':
                begin
                    Trace.SetRange(Id, 99);
                    Trace.DeleteAll();
                end;
            'read':
                if Trace.FindFirst() then;
        end;
        Error('line refused');
    end;
}

codeunit 50104 "RL Nothing"
{
    trigger OnRun()
    begin
    end;
}

page 50106 "RL Lines"
{
    PageType = ListPart;
    SourceTable = "RL Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNo; Rec.LineNo) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Pieces; Rec.Pieces) { ApplicationArea = All; }
                field(Remark; Rec.Remark) { ApplicationArea = All; }
            }
        }
    }
}

page 50107 "RL Info"
{
    PageType = CardPart;
    SourceTable = "RL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }
}

page 50108 "RL Doc"
{
    PageType = Document;
    SourceTable = "RL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update();
                    end;
                }
            }
            part(Lines; "RL Lines")
            {
                ApplicationArea = All;
                SubPageLink = DocCode = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Info; "RL Info")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
            part(Hidden; "RL Info")
            {
                ApplicationArea = All;
                Visible = false;
                SubPageLink = "Code" = field("Code");
            }
            part(Extra; "RL Info")
            {
                ApplicationArea = All;
                Visible = ExtraVisible;
            }
        }
    }

    var
        Log: Codeunit "RL Log";
        ExtraVisible: Boolean;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed();
    end;
}

page 50109 "RL Plain Doc"
{
    PageType = Document;
    SourceTable = "RL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update();
                    end;
                }
            }
            part(Lines; "RL Lines")
            {
                ApplicationArea = All;
                SubPageLink = DocCode = field("Code");
            }
        }
    }

    var
        Log: Codeunit "RL Log";
        ExtraVisible: Boolean;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed();
    end;
}

page 50110 "RL Card"
{
    PageType = Card;
    SourceTable = "RL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update();
                    end;
                }
            }
            part(Lines; "RL Lines")
            {
                ApplicationArea = All;
                SubPageLink = DocCode = field("Code");
            }
        }
        area(FactBoxes)
        {
            part(Info; "RL Info")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
            part(Hidden; "RL Info")
            {
                ApplicationArea = All;
                Visible = false;
                SubPageLink = "Code" = field("Code");
            }
            part(Extra; "RL Info")
            {
                ApplicationArea = All;
                Visible = ExtraVisible;
            }
        }
    }

    var
        Log: Codeunit "RL Log";
        ExtraVisible: Boolean;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Closed();
    end;
}

codeunit 50121 "RL Manual"
{
    EventSubscriberInstance = Manual;
}

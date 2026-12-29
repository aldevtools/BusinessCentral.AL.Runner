table 79900 "NB TG Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; Note; Text[10]) { }
        field(5; Look; Code[10])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NB TG Look".Kind where("No." = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(K2; Kind) { }
    }
}

codeunit 79901 "NB TG Setup"
{
    SingleInstance = true;

    var
        FirstNo: Integer;
        LastNo: Integer;

    procedure Set(NewFirst: Integer; NewLast: Integer)
    begin
        FirstNo := NewFirst;
        LastNo := NewLast;
    end;

    procedure KindOf(No: Integer): Code[10]
    begin
        if (No >= FirstNo) and (No <= LastNo) then
            exit('YES');
        exit('NO');
    end;
}

page 79902 "NB TG Part"
{
    PageType = ListPart;
    SourceTable = "NB TG Row";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }
}

page 79903 "NB TG Plain"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79904 "NB TG Curr"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79905 "NB TG Next"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79906 "NB TG No Get"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;



    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79907 "NB TG Reads"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Before: Integer;
    begin
        Before := Rec."No.";
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79908 "NB TG Branch"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '-' then
            exit(Rec.FindFirst());
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79909 "NB TG Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79910 "NB TG Hosting"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
            part(Lines; "NB TG Part") { }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79911 "NB TG Extended"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79912 "NB TG Stored"
{
    PageType = List;
    SourceTable = "NB TG Row";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

pageextension 79913 "NB TG Ext" extends "NB TG Extended"
{
}

page 79951 "NB TG Editable"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79952 "NB TG Viewed"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;
    SourceTableView = sorting("No.");

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79953 "NB TG Keyed Open"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
        Rec.SetCurrentKey(Kind);
        Rec.FindLast();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79954 "NB TG Two Only"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 29 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79955 "NB TG Two Keys"
{
    PageType = List;
    SourceTable = "NB TG Pair";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Part := Setup.KindOf(No);
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79957 "NB TG Open Filter"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
        Rec.SetRange(Note, 'YES');
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79958 "NB TG Group Filter"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
        Rec.FilterGroup(2);
        Rec.SetRange(Note, 'YES');
        Rec.FilterGroup(0);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79959 "NB TG Blank Kind"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            if Rec.Kind = 'YES' then
                Rec.Kind := '';
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79971 "NB TG Tree"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                IndentationColumn = Level;
                ShowAsTree = true;
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
        Level: Integer;
}

page 79973 "NB TG Subscribed"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79974 "NB TG Sets Rec"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
        Rec.Note := 'SEEN';
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

page 79975 "NB TG FlowField"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
        Look: Record "NB TG Look";
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 30 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
            if Look.Get(No) then
                Look.Delete();
            Look."No." := No;
            Look.Kind := Rec.Kind;
            Look.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

table 79976 "NB TG Look"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 79977 "NB TG Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB TG Subscribed", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Seen(var Rec: Record "NB TG Row")
    begin
    end;
}

page 79981 "NB TG Empty"
{
    PageType = List;
    SourceTable = "NB TG Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { }
                field(Seen; Seen) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for No := 1 to 0 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Kind := Setup.KindOf(No);
            Rec.Note := Rec.Kind;
            Rec.Insert();
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Seen := Rec."No.";
    end;


    var
        Setup: Codeunit "NB TG Setup";
        Seen: Integer;
}

table 79956 "NB TG Pair"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; Note; Text[10]) { }
        field(4; Part; Code[10]) { }
    }
    keys
    {
        key(PK; "No.", Part) { Clustered = true; }
    }
}

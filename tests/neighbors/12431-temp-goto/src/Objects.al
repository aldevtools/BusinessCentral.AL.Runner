table 79900 "NB TG Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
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

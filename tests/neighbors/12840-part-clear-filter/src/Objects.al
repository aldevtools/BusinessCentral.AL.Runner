table 50100 "NB Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
        field(3; Selected; Boolean) { }
        field(4; Head; Code[10]) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(Comp; "Component No.") { }
    }
}

table 50101 "NB Head"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 50100 "NB Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(L: Text)
    begin
        T += L + ';';
    end;

    procedure Take() R: Text
    begin
        R := T;
        T := '';
    end;
}

page 50100 "NB Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) {  }
            }
        }
    }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N' + Format(Steps));
        exit(Rec.Next(Steps));
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50101 "NB Plain Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) {  }
            }
        }
    }

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        if Rec.FindFirst() then;
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50102 "NB Validate Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) { trigger OnValidate() begin end; }
            }
        }
    }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N' + Format(Steps));
        exit(Rec.Next(Steps));
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50110 "NB Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
        }
    }
}

page 50111 "NB Document"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
        }
    }
}

page 50112 "NB ListPlus"
{
    PageType = ListPlus;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
        }
    }
}

page 50113 "NB Source Card"
{
    PageType = Card;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
        }
    }
}

page 50114 "NB Linked Card"
{
    PageType = Card;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { SubPageLink = Head = field(Code); }
        }
    }
}

page 50115 "NB Two Parts"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
            part(Second; "NB Part") { }
        }
    }
}

page 50116 "NB Trigger Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { }
        }
    }

    trigger OnOpenPage()
    begin
    end;
}

page 50117 "NB Plain Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Plain Part") { }
        }
    }
}

page 50118 "NB Validate Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Validate Part") { }
        }
    }
}

page 50103 "NB View Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    SourceTableView = where(Head = const('H'));

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) {  }
            }
        }
    }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N' + Format(Steps));
        exit(Rec.Next(Steps));
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50104 "NB Code Filter Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) {  }
            }
        }
    }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        Rec.SetRange(Head, 'H');
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N' + Format(Steps));
        exit(Rec.Next(Steps));
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50105 "NB FindOnly Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Component No."; Rec."Component No.") { }
                field(Selected; Rec.Selected) {  }
            }
        }
    }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        AddRow(1, 'BIKE');
        AddRow(2, 'WHEEL');
        AddRow(3, 'WASHER');
        if Rec.FindFirst() then;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    local procedure AddRow(LineNo: Integer; ComponentNo: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Head := 'H';
        Rec.Insert();
    end;
}

page 50119 "NB View Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB View Part") { }
        }
    }
}

page 50120 "NB Code Filter Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Code Filter Part") { }
        }
    }
}

page 50121 "NB FindOnly Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB FindOnly Part") { }
        }
    }
}

page 50122 "NB ReadOnly Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB Part") { Editable = false; }
        }
    }
}

page 50123 "NB View Document"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            part(Lines; "NB View Part") { }
        }
    }
}

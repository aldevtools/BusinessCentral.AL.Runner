// Fixtures of the WrR3 tests (al-runner issue 6924). local object: each page shape is what its cells measure.

page 50110 "LT WR3 Card"
{
    PageType = Card;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SelectAllAction) { ApplicationArea = All; trigger OnAction() begin SelectAll(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        if OpenFilter <> '' then begin
            Rec.SetRange("Document No.", OpenFilter);
            if Rec.FindFirst() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        OrderNo: Code[20];
        LineSelected: Boolean;
        Mode: Text;
        OpenFilter: Code[20];

    procedure SetMode(NewMode: Text; NewOpenFilter: Code[20])
    begin
        Mode := NewMode;
        OpenFilter := NewOpenFilter;
    end;

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "LT WR2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure Body()
    var
        Other: Record "LT WR2 Line" temporary;
        NoUpdate: Boolean;
        Op: Text;
    begin
        Log.Add('[' + Rec.Tag);
        Other.Copy(Rec, true);
        Other.Reset();
        Op := Mode;
        if Op.StartsWith('noupd-') then begin
            NoUpdate := true;
            Op := CopyStr(Op, 7);
        end;
        case Op of
            'insert':
                InsertRow(Other, 'P2', 5000, 'B0');
            'insmatch':
                InsertRow(Other, 'P9', 5000, 'Z0');
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'clear':
                Rec.SetRange("Document No.");
            'reset':
                Rec.Reset();
        end;
        if not NoUpdate then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    local procedure InsertRow(var Other: Record "LT WR2 Line" temporary; DocNo: Code[20]; LineNo: Integer; NewTag: Code[10])
    begin
        Other.Init();
        Other."Document No." := DocNo;
        Other."Line No." := LineNo;
        Other.Tag := NewTag;
        Other.Insert();
    end;
}

page 50111 "LT WR3 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SelectAllAction) { ApplicationArea = All; trigger OnAction() begin SelectAll(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        if OpenFilter <> '' then begin
            Rec.SetRange("Document No.", OpenFilter);
            if Rec.FindFirst() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        OrderNo: Code[20];
        LineSelected: Boolean;
        Mode: Text;
        OpenFilter: Code[20];

    procedure SetMode(NewMode: Text; NewOpenFilter: Code[20])
    begin
        Mode := NewMode;
        OpenFilter := NewOpenFilter;
    end;

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "LT WR2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure Body()
    var
        Other: Record "LT WR2 Line" temporary;
        NoUpdate: Boolean;
        Op: Text;
    begin
        Log.Add('[' + Rec.Tag);
        Other.Copy(Rec, true);
        Other.Reset();
        Op := Mode;
        if Op.StartsWith('noupd-') then begin
            NoUpdate := true;
            Op := CopyStr(Op, 7);
        end;
        case Op of
            'insert':
                InsertRow(Other, 'P2', 5000, 'B0');
            'insmatch':
                InsertRow(Other, 'P9', 5000, 'Z0');
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'clear':
                Rec.SetRange("Document No.");
            'reset':
                Rec.Reset();
        end;
        if not NoUpdate then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    local procedure InsertRow(var Other: Record "LT WR2 Line" temporary; DocNo: Code[20]; LineNo: Integer; NewTag: Code[10])
    begin
        Other.Init();
        Other."Document No." := DocNo;
        Other."Line No." := LineNo;
        Other.Tag := NewTag;
        Other.Insert();
    end;
}

page 50112 "LT WR3 Ws"
{
    PageType = Worksheet;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SelectAllAction) { ApplicationArea = All; trigger OnAction() begin SelectAll(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        if OpenFilter <> '' then begin
            Rec.SetRange("Document No.", OpenFilter);
            if Rec.FindFirst() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        OrderNo: Code[20];
        LineSelected: Boolean;
        Mode: Text;
        OpenFilter: Code[20];

    procedure SetMode(NewMode: Text; NewOpenFilter: Code[20])
    begin
        Mode := NewMode;
        OpenFilter := NewOpenFilter;
    end;

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "LT WR2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure Body()
    var
        Other: Record "LT WR2 Line" temporary;
        NoUpdate: Boolean;
        Op: Text;
    begin
        Log.Add('[' + Rec.Tag);
        Other.Copy(Rec, true);
        Other.Reset();
        Op := Mode;
        if Op.StartsWith('noupd-') then begin
            NoUpdate := true;
            Op := CopyStr(Op, 7);
        end;
        case Op of
            'insert':
                InsertRow(Other, 'P2', 5000, 'B0');
            'insmatch':
                InsertRow(Other, 'P9', 5000, 'Z0');
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'clear':
                Rec.SetRange("Document No.");
            'reset':
                Rec.Reset();
        end;
        if not NoUpdate then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    local procedure InsertRow(var Other: Record "LT WR2 Line" temporary; DocNo: Code[20]; LineNo: Integer; NewTag: Code[10])
    begin
        Other.Init();
        Other."Document No." := DocNo;
        Other."Line No." := LineNo;
        Other.Tag := NewTag;
        Other.Insert();
    end;
}

page 50113 "LT WR3 WsIns"
{
    PageType = Worksheet;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SelectAllAction) { ApplicationArea = All; trigger OnAction() begin SelectAll(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        if OpenFilter <> '' then begin
            Rec.SetRange("Document No.", OpenFilter);
            if Rec.FindFirst() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        OrderNo: Code[20];
        LineSelected: Boolean;
        Mode: Text;
        OpenFilter: Code[20];

    procedure SetMode(NewMode: Text; NewOpenFilter: Code[20])
    begin
        Mode := NewMode;
        OpenFilter := NewOpenFilter;
    end;

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "LT WR2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure Body()
    var
        Other: Record "LT WR2 Line" temporary;
        NoUpdate: Boolean;
        Op: Text;
    begin
        Log.Add('[' + Rec.Tag);
        Other.Copy(Rec, true);
        Other.Reset();
        Op := Mode;
        if Op.StartsWith('noupd-') then begin
            NoUpdate := true;
            Op := CopyStr(Op, 7);
        end;
        case Op of
            'insert':
                InsertRow(Other, 'P2', 5000, 'B0');
            'insmatch':
                InsertRow(Other, 'P9', 5000, 'Z0');
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'clear':
                Rec.SetRange("Document No.");
            'reset':
                Rec.Reset();
        end;
        if not NoUpdate then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    local procedure InsertRow(var Other: Record "LT WR2 Line" temporary; DocNo: Code[20]; LineNo: Integer; NewTag: Code[10])
    begin
        Other.Init();
        Other."Document No." := DocNo;
        Other."Line No." := LineNo;
        Other.Tag := NewTag;
        Other.Insert();
    end;
}

page 50114 "LT WR3 List"
{
    PageType = List;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SelectAllAction) { ApplicationArea = All; trigger OnAction() begin SelectAll(); end; }
        }
    }

    trigger OnOpenPage()
    begin
        if OpenFilter <> '' then begin
            Rec.SetRange("Document No.", OpenFilter);
            if Rec.FindFirst() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        OrderNo: Code[20];
        LineSelected: Boolean;
        Mode: Text;
        OpenFilter: Code[20];

    procedure SetMode(NewMode: Text; NewOpenFilter: Code[20])
    begin
        Mode := NewMode;
        OpenFilter := NewOpenFilter;
    end;

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "LT WR2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure Body()
    var
        Other: Record "LT WR2 Line" temporary;
        NoUpdate: Boolean;
        Op: Text;
    begin
        Log.Add('[' + Rec.Tag);
        Other.Copy(Rec, true);
        Other.Reset();
        Op := Mode;
        if Op.StartsWith('noupd-') then begin
            NoUpdate := true;
            Op := CopyStr(Op, 7);
        end;
        case Op of
            'insert':
                InsertRow(Other, 'P2', 5000, 'B0');
            'insmatch':
                InsertRow(Other, 'P9', 5000, 'Z0');
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'clear':
                Rec.SetRange("Document No.");
            'reset':
                Rec.Reset();
        end;
        if not NoUpdate then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    local procedure InsertRow(var Other: Record "LT WR2 Line" temporary; DocNo: Code[20]; LineNo: Integer; NewTag: Code[10])
    begin
        Other.Init();
        Other."Document No." := DocNo;
        Other."Line No." := LineNo;
        Other.Tag := NewTag;
        Other.Insert();
    end;
}

page 50115 "LT WR3 AGR"
{
    PageType = List;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
}

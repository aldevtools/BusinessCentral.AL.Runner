page 50110 "P2 Card"
{
    
PageType = Card;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;    InsertAllowed = false;    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50111 "P2 ListPlus"
{
    
PageType = ListPlus;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;    InsertAllowed = false;    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50113 "P2 WsIns"
{
    
PageType = Worksheet;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50114 "P2 ListIns"
{
    
PageType = List;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50119 "P2 ExtTwo"
{
    
PageType = Worksheet;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;    InsertAllowed = false;    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
pageextension 50121 "P2 ExtTwo A" extends "P2 ExtTwo"
{
    actions { addlast(Processing) { action(ExtAct1) { ApplicationArea = All; } } }
}
pageextension 50122 "P2 ExtTwo B" extends "P2 ExtTwo"
{
    actions { addlast(Processing) { action(ExtAct2) { ApplicationArea = All; } } }
}
page 50140 "P2 H2"
{
    
PageType = Worksheet;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;    InsertAllowed = false;    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(BoundTag; Rec."No.") { ApplicationArea = All;
                    trigger OnValidate() begin OrderNo := 'P2'; SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field(RepVarFld; RepVar) { ApplicationArea = All;
                    trigger OnValidate() begin OrderNo := RepVar; SetFilters(); end; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50141 "P2 Base"
{
    
PageType = Worksheet;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    SourceTableTemporary = true;    InsertAllowed = false;    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
                field(PlannedDateFld; PlannedDate) { ApplicationArea = All; trigger OnValidate() begin SetFilters(); end; }
            }
            repeater(Lines)
            {
                field(SelFld; LineSelected) { ApplicationArea = All; Editable = true;
                    trigger OnValidate() begin Log.Add('v:' + Rec.Tag); end; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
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
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        OrderNo: Code[20];
        PlannedDate: Date;
        RepVar: Code[20];
        LineSelected: Boolean;
        Mode: Text;
    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;
    procedure SetLinesToDisplay(var TempLine: Record "P2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
    local procedure SelectAll()
    var
        TempLine: Record "P2 Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;
    local procedure SetFilters()
    var
        Other: Record "P2 Line" temporary;
        Real: Record "P2 Other";
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange("Document No.");
        Rec.SetRange("Planned Receipt Date");
        if OrderNo <> '' then
            Rec.SetRange("Document No.", OrderNo);
        if PlannedDate <> 0D then
            Rec.SetRange("Planned Receipt Date", 0D, PlannedDate);
        Other.Copy(Rec, true);
        Other.Reset();
        case Mode of
            'insother':
                begin
                    Other.Init();
                    Other."Document No." := 'P2';
                    Other."Line No." := 5000;
                    Other.Tag := 'B0';
                    Other.Insert();
                end;
            'delother':
                if Other.Get('P2', 30000) then
                    Other.Delete();
            'delfirst':
                if Other.Get('P2', 10000) then
                    Other.Delete();
            'delcur':
                Rec.Delete();
            'modother':
                if Other.Get('P2', 10000) then begin
                    Other.Tag := 'M1';
                    Other.Modify();
                end;
            'findlast':
                if Rec.FindLast() then;
            'findfirst':
                if Rec.FindFirst() then;
            'next':
                if Rec.Next() = 0 then;
            'assign':
                Rec."No." := 'Z9';
            'modcur':
                begin
                    Rec."No." := 'Z9';
                    Rec.Modify();
                end;
            'real':
                begin
                    if Real.FindLast() then;
                    Real."Entry No." += 1;
                    Real.Insert();
                end;
            'commit':
                Commit();
            'error':
                Error('boom');
            'errorafter':
                ;
        end;
        CurrPage.Update(false);
        if Mode = 'errorafter' then
            Error('boom');
        Log.Add(']' + Rec.Tag);
    end;
}
page 50142 "P2 SQ"
{
    
PageType = List;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(FiltFld; Filt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("No.");
                        if Filt <> '' then
                            Rec.SetRange("No.", Filt);
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field(AmountBZ; Rec.Amount) { ApplicationArea = All; BlankZero = true; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Noop) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin Log.Add('U'); CurrPage.Update(false); end; }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        Filt: Code[20];
        RO: Boolean;

}
page 50146 "P2 SQ NOINS"
{
    
PageType = List;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(FiltFld; Filt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("No.");
                        if Filt <> '' then
                            Rec.SetRange("No.", Filt);
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field(AmountBZ; Rec.Amount) { ApplicationArea = All; BlankZero = true; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Noop) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin Log.Add('U'); CurrPage.Update(false); end; }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        Filt: Code[20];
        RO: Boolean;

}
page 50147 "P2 AGR"
{
    
PageType = List;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(FiltFld; Filt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("No.");
                        if Filt <> '' then
                            Rec.SetRange("No.", Filt);
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field(AmountBZ; Rec.Amount) { ApplicationArea = All; BlankZero = true; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Noop) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin Log.Add('U'); CurrPage.Update(false); end; }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        Filt: Code[20];
        RO: Boolean;

}

page 50190 "P2 AGR NoInsert"
{
    
PageType = List; InsertAllowed = false;    SourceTable = "P2 Line";    ApplicationArea = All;    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(FiltFld; Filt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("No.");
                        if Filt <> '' then
                            Rec.SetRange("No.", Filt);
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field(AmountBZ; Rec.Amount) { ApplicationArea = All; BlankZero = true; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Noop) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin Log.Add('U'); CurrPage.Update(false); end; }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;
    var
        Log: Codeunit "P2 Log";
        Filt: Code[20];
        RO: Boolean;

}

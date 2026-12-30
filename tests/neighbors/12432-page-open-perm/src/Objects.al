table 50100 "NP Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "NP Extra" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "NP List"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    procedure Nothing()
    begin
    end;

    procedure Narrow()
    begin
        Rec.SetFilter(Code, 'A');
    end;
}
page 50101 "NP Ext"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50102 "NP Sub"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50103 "NP Sheet"
{
    PageType = Worksheet; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50104 "NP Temp"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    trigger OnOpenPage()
    begin
        Rec.Code := 'A';
        Rec.Insert();
    end;
}
page 50105 "NP CaptionML"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; CaptionML = ENU = 'NP Ml';
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50106 "NP Card"
{
    PageType = Card; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    procedure Nothing()
    begin
    end;

    procedure Narrow()
    begin
        Rec.SetFilter(Code, 'A');
    end;
}
page 50107 "NP Later"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Rec.Code = 'B' then
            if Extra.Get(Rec.Code) then;
    end;
}
page 50108 "NP Outer"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnOpenPage()
    begin
        Page.Run(Page::"NP List");
    end;

    procedure OpenList()
    begin
        Page.Run(Page::"NP List");
    end;
}
page 50110 "NP In Init"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnInit()
    var Extra: Record "NP Extra";
    begin
        Extra.Get('A');
    end;
}
page 50111 "NP In Open"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnOpenPage()
    var Extra: Record "NP Extra";
    begin
        Extra.Get('A');
    end;
}
page 50112 "NP In Row"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        Extra.Get('A');
    end;
}
page 50113 "NP Outer Init"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Nest: Codeunit "NP Nest";
    begin
        Nest.Init();
    end;
}
page 50114 "NP Outer Open"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Nest: Codeunit "NP Nest";
    begin
        Nest.Open();
    end;
}
page 50115 "NP Outer Row"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Nest: Codeunit "NP Nest";
    begin
        Nest.Row();
    end;
}
page 50120 "NP With Part"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } part(P; "NP Part") { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50121 "NP Part"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } } } }
}
page 50122 "NP With OnOpen"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } }  } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    trigger OnOpenPage()
    begin
    end;
}
page 50123 "NP With Find"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; 
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } }  } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}
page 50124 "NP Sorted"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; SourceTableView = sorting(Code);
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } }  } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
page 50125 "NP ReadOnly"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(R) { field(CodeCtl; Rec.Code) { ApplicationArea = All; } }  } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;
}
codeunit 50103 "NP Nest"
{
    procedure Init() var P: TestPage "NP In Init"; begin P.OpenView(); end;
    procedure Open() var P: TestPage "NP In Open"; begin P.OpenView(); end;
    procedure Row() var P: TestPage "NP In Row"; begin P.OpenView(); end;
}
page 50126 "NP Expr"
{
    PageType = List; SourceTable = "NP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(CodeCtl; Upper()) { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord()
    var Extra: Record "NP Extra";
    begin
        if Extra.Get(Rec.Code) then;
    end;

    local procedure Upper(): Text
    begin
        exit(UpperCase(Rec.Code));
    end;
}
pageextension 50100 "NP Ext Ext" extends "NP Ext" { }
codeunit 50101 "NP Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NP Sub", 'OnOpenPageEvent', '', false, false)]
    local procedure Opened(var Rec: Record "NP Row")
    begin
    end;
}
codeunit 50102 "NP Opener"
{
    trigger OnRun()
    begin
        Page.Run(Page::"NP List");
    end;
}
permissionset 50100 "NP DENY"
{
    Assignable = true;
    Permissions = tabledata "NP Row" = RIMD, page "NP List" = X, page "NP Ext" = X, page "NP Sub" = X, page "NP Sheet" = X,
        page "NP Temp" = X, page "NP CaptionML" = X, page "NP Card" = X, page "NP Later" = X, page "NP Outer" = X, page "NP In Init" = X, page "NP In Open" = X, page "NP In Row" = X, page "NP Outer Init" = X, page "NP Outer Open" = X, page "NP Outer Row" = X, page "NP With Part" = X, page "NP Part" = X, page "NP With OnOpen" = X, page "NP With Find" = X, page "NP Sorted" = X, page "NP ReadOnly" = X, page "NP Expr" = X;
}

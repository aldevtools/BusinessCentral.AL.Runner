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
        page "NP Temp" = X, page "NP CaptionML" = X, page "NP Card" = X, page "NP Later" = X, page "NP Outer" = X;
}

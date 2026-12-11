table 75680 "LLM Ext Res"
{
    DataClassification = SystemMetadata;
    LookupPageId = "LLM Ext Res List";
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(3; "Region Code"; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "LLM Log";
    begin
        Log.Add('T-mod ' + Rec."No." + ' ' + Rec.Name);
        if Rec.Name = 'FAILMOD' then
            Error('LLM table modify refused');
    end;
}

page 75681 "LLM Ext Res List"
{
    PageType = List;
    SourceTable = "LLM Ext Res";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 75682 "LLM Ext Res Part"
{
    PageType = ListPart;
    SourceTable = "LLM Ext Res";
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

tableextension 75683 "LLM Ext Res Ext" extends "LLM Ext Res"
{
    fields { field(75683; ExtraCode; Code[10]) { DataClassification = SystemMetadata; } }
}

page 75691 "LLM Ext Table Host"
{
    PageType = List;
    SourceTable = "LLM Ext Res";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Filters)
            {
                field(ResourceNo; Setting."Resource No.")
                {
                    ApplicationArea = All;
                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Resource: Record "LLM Ext Res";
                    begin
                        Log.Add('lookup');
                        if Page.RunModal(Page::"LLM Ext Res List", Resource) <> Action::LookupOK then
                            exit(false);
                        Text := Resource."No.";
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        Log.Add('validate ' + Format(Setting."Resource No."));
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(GroupCode; Rec."Group Code") { ApplicationArea = All; }
            }
            part(Resources; "LLM Ext Res Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No."), "Group Code" = field("Group Code"), "Region Code" = field("Region Code");
            }
        }
    }

    trigger OnOpenPage()
    begin
        if not Setting.Get() then
            Setting.Insert();
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M ' + Rec."No." + ' ' + Rec.Name);
        exit(Rec.Name <> 'DENY');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr ' + Rec."No.");
    end;

    var
        Setting: Record "LLM Setting";
        Log: Codeunit "LLM Log";
}

// The refused shape in a codeunit of its own, so that no other test runs after it.
codeunit 75690 "LLM Refused Ext Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LLM Log";

    local procedure Setup()
    var
        Setting: Record "LLM Setting";
        Resource: Record "LLM Ext Res";
    begin
        Log.Take();
        Setting.DeleteAll();
        Resource.DeleteAll();
        AddResource('R1', 'G1');
        AddResource('R2', 'G1');
        AddResource('R3', 'G2');
        Commit();
    end;

    local procedure AddResource(No: Code[20]; GroupCode: Code[20])
    var
        Resource: Record "LLM Ext Res";
    begin
        Resource."No." := No;
        Resource."Group Code" := GroupCode;
        Resource.Name := LowerCase(No);
        Resource.Insert();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('PickSecond')]
    procedure SaveFails()
    var
        Host: TestPage "LLM Ext Table Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('FAILMOD');
        Log.Take();
        asserterror Host.ResourceNo.Lookup();
    end;

    [ModalPageHandler]
    procedure PickSecond(var ResourceList: TestPage "LLM Ext Res List")
    begin
        ResourceList.GoToKey('R2');
        ResourceList.OK().Invoke();
    end;
}

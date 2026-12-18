page 75695 "LLM Raise Host"
{
    PageType = List;
    SourceTable = "LLM Resource";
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
                        Resource: Record "LLM Resource";
                    begin
                        Log.Add('lookup');
                        if Page.RunModal(Page::"LLM Resource List", Resource) <> Action::LookupOK then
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
            part(Resources; "LLM Resource Part")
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
        if Rec.Name = 'FAILMOD' then
            Error('LLM host modify refused');
        exit(true);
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
codeunit 75694 "LLM Refused Raise Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LLM Log";

    local procedure Setup()
    var
        Setting: Record "LLM Setting";
        Resource: Record "LLM Resource";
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
        Resource: Record "LLM Resource";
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
        Host: TestPage "LLM Raise Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('FAILMOD');
        Log.Take();
        asserterror Host.ResourceNo.Lookup();
    end;

    [ModalPageHandler]
    procedure PickSecond(var ResourceList: TestPage "LLM Resource List")
    begin
        ResourceList.GoToKey('R2');
        ResourceList.OK().Invoke();
    end;
}

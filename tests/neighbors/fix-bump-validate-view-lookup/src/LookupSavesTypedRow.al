table 75650 "LLM Setting"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Primary Key"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; "Resource No."; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Primary Key") { Clustered = true; } }
}

table 75651 "LLM Resource"
{
    DataClassification = SystemMetadata;
    LookupPageId = "LLM Resource List";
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

page 75652 "LLM Resource List"
{
    PageType = List;
    SourceTable = "LLM Resource";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 75653 "LLM Resource Part"
{
    PageType = ListPart;
    SourceTable = "LLM Resource";
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

codeunit 75655 "LLM Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ';';
        Entries += Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}
page 75654 "LLM Probe Host"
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
                        Log.Add('validate ' + Setting."Resource No.");
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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

page 75657 "LLM No ModifyRecord Host"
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
                        Log.Add('validate ' + Setting."Resource No.");
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr ' + Rec."No.");
    end;

    var
        Setting: Record "LLM Setting";
        Log: Codeunit "LLM Log";
}

page 75658 "LLM No Part Host"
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
                        Log.Add('validate ' + Setting."Resource No.");
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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

page 75659 "LLM AGR Host"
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
                        Log.Add('validate ' + Setting."Resource No.");
                        Setting.Modify();
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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
        exit(Rec.Name <> 'DENY');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr ' + Rec."No.");
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr ' + Rec."No.");
    end;

    var
        Setting: Record "LLM Setting";
        Log: Codeunit "LLM Log";
}

codeunit 75660 "LLM Neighbor Tests"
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

    // The probe's host, the row typed with a value that saves (LookupLeftMoveStops.al:613).
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveWorks()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;M R1 typed;T-mod R1 typed;validate R2', Log.Take());
    end;

    // The probe's host, OnModifyRecord answers false (:582).
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveDenied()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('DENY');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;M R1 DENY;validate R2', Log.Take());
    end;

    // The probe's host, no typed row: nothing to save.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_NotTyped()
    var
        Host: TestPage "LLM Probe Host";
    begin
        Setup();
        Host.OpenEdit();
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    // A host without OnModifyRecord: main's path.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure NoModifyRecordHost_Typed()
    var
        Host: TestPage "LLM No ModifyRecord Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    // A host without a part: main's path.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure NoPartHost_Typed()
    var
        Host: TestPage "LLM No Part Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    // A host with OnAfterGetRecord: main's path.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure AgrHost_Typed()
    var
        Host: TestPage "LLM AGR Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Name.SetValue('typed');
        Log.Take();
        Host.ResourceNo.Lookup();
        Check('lookup;validate R2', Log.Take());
    end;

    [ModalPageHandler]
    procedure PickSecond(var ResourceList: TestPage "LLM Resource List")
    begin
        ResourceList.GoToKey('R2');
        ResourceList.OK().Invoke();
    end;
}

// The refused shape in a codeunit of its own, so that no other test runs after it.
codeunit 75661 "LLM Neighbor Refused Tests"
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

    // The probe's host, the table's OnModify raises: refused.
    [Test]
    [HandlerFunctions('PickSecond')]
    procedure ProbeHost_SaveFails()
    var
        Host: TestPage "LLM Probe Host";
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

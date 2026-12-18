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

page 75662 "LLM B1 Array Host"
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
                field(ResourceNo; Settings[1]."Resource No.")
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
                        Log.Add('validate ' + Format(Settings[1]."Resource No."));
                        Settings[1].Modify();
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
        if not Settings[1].Get() then
            Settings[1].Insert();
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
        Settings: array[2] of Record "LLM Setting";
        Log: Codeunit "LLM Log";
}

page 75663 "LLM B2 Own Array Host"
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
                field(ResourceNo; Rows[1]."Region Code")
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
                        Log.Add('validate ' + Format(Rows[1]."Region Code"));
                        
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
        Rows[1].FindFirst();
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
        Rows: array[2] of Record "LLM Resource";
        Log: Codeunit "LLM Log";
}

page 75664 "LLM B3 Temp Host"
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
        exit(Rec.Name <> 'DENY');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr ' + Rec."No.");
    end;

    var
        Setting: Record "LLM Setting" temporary;
        Log: Codeunit "LLM Log";
}

page 75665 "LLM B4 Own Global Host"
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
                field(ResourceNo; Other."Region Code")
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
                        Log.Add('validate ' + Format(Other."Region Code"));
                        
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
        Other.FindFirst();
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
        Other: Record "LLM Resource";
        Log: Codeunit "LLM Log";
}

page 75666 "LLM B5 Plain Var Host"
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
                field(ResourceNo; Plain)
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
                        Log.Add('validate ' + Format(Plain));
                        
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
        Plain := '';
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
        Plain: Code[20];
        Log: Codeunit "LLM Log";
}

page 75667 "LLM B6 Rec Field Host"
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
                field(ResourceNo; Rec."Region Code")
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
                        Log.Add('validate ' + Format(Rec."Region Code"));
                        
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

page 75668 "LLM D2 Page Var Host"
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
                field(Marker; MarkerText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Rec."Region Code" := 'MARK';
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
        exit(Rec.Name <> 'DENY');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr ' + Rec."No.");
    end;

    var
        Setting: Record "LLM Setting";
        MarkerText: Text;
        Log: Codeunit "LLM Log";
}

page 75669 "LLM D4 Lookup Writes Rec Host"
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
                        Rec."Region Code" := 'LKW';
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

page 75670 "LLM ModifyAllowed Host"
{
    PageType = List;
    SourceTable = "LLM Resource";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;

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

page 75671 "LLM Ext Page Host"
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

pageextension 75672 "LLM Ext Page Host Ext" extends "LLM Ext Page Host"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('agr-ext ' + Rec."No.");
    end;

    var
        Log: Codeunit "LLM Log";
}

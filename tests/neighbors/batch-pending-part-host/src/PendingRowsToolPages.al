// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-pages
// Scope: in-scope
// Fixtures used: the parts and tables of PendingRowsAtPartCall.al
// local object: host pages with actions and control triggers, and the codeunit that one action runs. They are under test.
// BC versions: 27-29

codeunit 62532 "PPH Run"
{
    trigger OnRun()
    var
        Log: Codeunit "PPH Log";
    begin
        Log.Add('RunCu');
    end;
}

page 62532 "PPH Tools Card"
{
    PageType = Card;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(TrgCtl; Trg)
            {
                ApplicationArea = All;

                trigger OnDrillDown()
                begin
                    Log.Add('Drill:' + Rec.Name);
                end;

                trigger OnLookup(var Text: Text): Boolean
                begin
                    Log.Add('Lookup:' + Rec.Name);
                end;

                trigger OnAssistEdit()
                begin
                    Log.Add('Assist:' + Rec.Name);
                end;
            }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt:' + Rec.Name);
                    
                end;
            }
            action(SaveIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('SaveIt:' + Rec.Name);
                    CurrPage.SaveRecord();
                end;
            }
            action(UpdIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('UpdIt:' + Rec.Name);
                    CurrPage.Update(true);
                end;
            }
            action(RefIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('RefIt:' + Rec.Name);
                    CurrPage.Update(false);
                end;
            }
            action(ModIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('ModIt:' + Rec.Name);
                    Rec.Modify();
                end;
            }
            action(RunCu)
            {
                ApplicationArea = All;
                RunObject = codeunit "PPH Run";
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
        Trg: Text[30];
}

page 62536 "PPH Tools Document"
{
    PageType = Document;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(TrgCtl; Trg)
            {
                ApplicationArea = All;

                trigger OnDrillDown()
                begin
                    Log.Add('Drill:' + Rec.Name);
                end;

                trigger OnLookup(var Text: Text): Boolean
                begin
                    Log.Add('Lookup:' + Rec.Name);
                end;

                trigger OnAssistEdit()
                begin
                    Log.Add('Assist:' + Rec.Name);
                end;
            }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt:' + Rec.Name);
                    
                end;
            }
            action(SaveIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('SaveIt:' + Rec.Name);
                    CurrPage.SaveRecord();
                end;
            }
            action(UpdIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('UpdIt:' + Rec.Name);
                    CurrPage.Update(true);
                end;
            }
            action(RefIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('RefIt:' + Rec.Name);
                    CurrPage.Update(false);
                end;
            }
            action(ModIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('ModIt:' + Rec.Name);
                    Rec.Modify();
                end;
            }
            action(RunCu)
            {
                ApplicationArea = All;
                RunObject = codeunit "PPH Run";
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
        Trg: Text[30];
}

page 62537 "PPH Tools ListPlus"
{
    PageType = ListPlus;
    SourceTable = "PPH Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            field(TrgCtl; Trg)
            {
                ApplicationArea = All;

                trigger OnDrillDown()
                begin
                    Log.Add('Drill:' + Rec.Name);
                end;

                trigger OnLookup(var Text: Text): Boolean
                begin
                    Log.Add('Lookup:' + Rec.Name);
                end;

                trigger OnAssistEdit()
                begin
                    Log.Add('Assist:' + Rec.Name);
                end;
            }
            part(Lines; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Others; "PPH Others") { ApplicationArea = All; }
            part(Extras; "PPH Extras") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Fbx; "PPH Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(FbxExtras; "PPH Extras") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('DoIt:' + Rec.Name);
                    
                end;
            }
            action(SaveIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('SaveIt:' + Rec.Name);
                    CurrPage.SaveRecord();
                end;
            }
            action(UpdIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('UpdIt:' + Rec.Name);
                    CurrPage.Update(true);
                end;
            }
            action(RefIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('RefIt:' + Rec.Name);
                    CurrPage.Update(false);
                end;
            }
            action(ModIt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('ModIt:' + Rec.Name);
                    Rec.Modify();
                end;
            }
            action(RunCu)
            {
                ApplicationArea = All;
                RunObject = codeunit "PPH Run";
            }
        }
    }

    var
        Log: Codeunit "PPH Log";
        Trg: Text[30];
}

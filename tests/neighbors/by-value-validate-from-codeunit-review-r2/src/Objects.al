// The page shapes of review round 2 of PR 10505 for a temporary Rec whose field's OnValidate hands Rec by value to a
// procedure of its own table. The page's Rec is written over by its own code before the Validate: a card closed by its
// deleted row (the forced close moves Rec to another row before OnQueryClosePage), `Rec := X` and `Rec.Copy(X)` in an
// action. Each hand-on logs the copy: temporary or not, its filters, filter group, Count, key, order and the Id it holds.
// The table holds three rows; a temporary record holds two of its own (ids 7 and 8, Kind 1).
table 51720 "BVR2 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
        field(3; Kind; Integer) { }
        field(4; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    local procedure Check(Row: Record "BVR2 Row")
    var
        Log: Codeunit "BVR2 Log";
    begin
        Log.Put(StrSubstNo('temp=%1 f={%2} grp=%3 n=%4 key=%5 asc=%6 id=%7', Row.IsTemporary(), Row.GetFilters(),
            Row.FilterGroup(), Row.Count(), Row.CurrentKey(), Row.Ascending(), Row.Id));
    end;
}

codeunit 51721 "BVR2 Log"
{
    SingleInstance = true;

    var
        Last: Text;
        QueryCloseValidates: Boolean;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take() Result: Text
    begin
        Result := Last;
        Last := '';
    end;

    procedure SetQueryCloseValidates(Value: Boolean)
    begin
        QueryCloseValidates := Value;
    end;

    procedure GetQueryCloseValidates(): Boolean
    begin
        exit(QueryCloseValidates);
    end;

    // A temporary record of this codeunit, validated here: called from a page action, no page holds it.
    procedure ValidateOwnTemp()
    var
        X: Record "BVR2 Row" temporary;
    begin
        FillTemp(X);
        X.SetRange(Kind, 1);
        X.FindFirst();
        X.Validate(Code2, 'H');
    end;

    procedure FillTemp(var T: Record "BVR2 Row" temporary)
    begin
        AddTemp(T, 7, 'G');
        AddTemp(T, 8, 'H');
    end;

    local procedure AddTemp(var T: Record "BVR2 Row" temporary; NewId: Integer; NewName: Text[50])
    begin
        T.Init();
        T.Id := NewId;
        T.Name := NewName;
        T.Kind := 1;
        T.Insert();
    end;
}

// A card whose source table is temporary and that fills no rows of its own: the test hands it a temporary record.
page 51722 "BVR2 Passed Card"
{
    PageType = Card;
    SourceTable = "BVR2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Validate(Code2, 'P');
                end;
            }
            action(DeleteCurrent)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete();
                end;
            }
            action(AssignThenValidate)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    X: Record "BVR2 Row" temporary;
                    Log: Codeunit "BVR2 Log";
                begin
                    Log.FillTemp(X);
                    X.SetRange(Kind, 1);
                    X.FindFirst();
                    Rec := X;
                    Rec.Validate(Code2, 'P');
                end;
            }
            action(CopyThenValidate)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    X: Record "BVR2 Row" temporary;
                    Log: Codeunit "BVR2 Log";
                begin
                    Log.FillTemp(X);
                    X.SetRange(Kind, 1);
                    X.FindFirst();
                    Rec.Copy(X);
                    Rec.Validate(Code2, 'P');
                end;
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "BVR2 Log";
    begin
        if Log.GetQueryCloseValidates() then
            Rec.Validate(Code2, 'Q');
        exit(true);
    end;
}

// A card whose source table is temporary; OnOpenPage fills it and filters Kind (the page of
// `A_Validate_Proc_TempPageAction_CardGroup0Filter`, corpus PR 2060 at 65a023b96e :3868).
page 51723 "BVR2 Filled Card"
{
    PageType = Card;
    SourceTable = "BVR2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } } }

    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Validate(Code2, 'P');
                end;
            }
            action(AssignThenValidate)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    X: Record "BVR2 Row" temporary;
                    Log: Codeunit "BVR2 Log";
                begin
                    Log.FillTemp(X);
                    X.SetRange(Kind, 1);
                    X.FindFirst();
                    Rec := X;
                    Rec.Validate(Code2, 'P');
                end;
            }
            action(HelperValidate)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "BVR2 Log";
                begin
                    Log.ValidateOwnTemp();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "BVR2 Log";
    begin
        Log.FillTemp(Rec);
        Rec.SetRange(Kind, 1);
        Rec.FindFirst();
    end;
}

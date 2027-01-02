table 54510 "NB78 View"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Blocked; Boolean) { }
        field(3; "On Posting"; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Flag; "On Posting") { }
    }
}

table 54511 "NB78 Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 54512 "NB78 None"
{
    Assignable = true;
    Permissions = tabledata "NB78 Other" = R;
}

permissionset 54513 "NB78 Read"
{
    Assignable = true;
    Permissions = tabledata "NB78 View" = R;
}

// Reads its own app's table with the grant rm, as a posting routine does before it updates.
codeunit 54514 "NB78 Update"
{
    Permissions = tabledata "NB78 View" = rm;

    procedure IsEmptyAt(OnPosting: Boolean; Level: IsolationLevel): Boolean
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, OnPosting, Level);
        exit(View.IsEmpty());
    end;

    procedure FindSetAt(Level: IsolationLevel): Boolean
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        exit(View.FindSet());
    end;

    procedure FindLastAt(Level: IsolationLevel): Boolean
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        exit(View.FindLast());
    end;

    procedure CountAt(Level: IsolationLevel): Integer
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        exit(View.Count());
    end;

    procedure NextAt(Level: IsolationLevel): Integer
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        exit(View.Next());
    end;

    procedure IsEmptyDescending(Level: IsolationLevel): Boolean
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        View.Ascending(false);
        exit(View.IsEmpty());
    end;

    procedure IsEmptyOtherKey(Level: IsolationLevel): Boolean
    var
        View: Record "NB78 View";
    begin
        SetFilters(View, true, Level);
        View.SetCurrentKey("On Posting");
        exit(View.IsEmpty());
    end;

    procedure IsEmptyRecordRef(Level: IsolationLevel): Boolean
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NB78 View");
        Ref.ReadIsolation := Level;
        Ref.Field(3).SetRange(true);
        exit(Ref.IsEmpty());
    end;

    procedure IsEmptyTemporary(Level: IsolationLevel): Boolean
    var
        TempView: Record "NB78 View" temporary;
    begin
        SetFilters(TempView, true, Level);
        exit(TempView.IsEmpty());
    end;

    local procedure SetFilters(var View: Record "NB78 View"; OnPosting: Boolean; Level: IsolationLevel)
    begin
        View.ReadIsolation := Level;
        View.SetRange(Blocked, false);
        View.SetRange("On Posting", OnPosting);
    end;
}

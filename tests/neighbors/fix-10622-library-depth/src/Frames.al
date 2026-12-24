codeunit 76045 "NB Frame Lib"
{
    var
        Holder: Codeunit "CNC Holder Real";

    procedure PostPick(var Row: Record "CKK Row")
    var
        Posting: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Spy";
        Success: Boolean;
    begin
        Clear(Posting);
        Posting.SetMode(1, false);
        Commit();
        Success := Posting.Run(Row);
        Spy.Put('result', Format(Success, 0, 9));
        Spy.Put('owner', Posting.OwnerState());
        Spy.Put('end', Posting.EndState());
        Spy.Put('after', Posting.State());
        Clear(Posting);
        Spy.Put('cleared', Posting.State());
    end;

    procedure MessageThenHandler()
    begin
        Message('go');
    end;

    procedure ConfirmThenHandler()
    begin
        if not Confirm('go', false) then
            Error('not confirmed');
    end;

    procedure MessageThenPost(var Row: Record "CKK Row")
    begin
        Message('note');
        PostPick(Row);
    end;

    procedure ConfirmThenPost(var Row: Record "CKK Row")
    begin
        if Confirm('note', false) then
            PostPick(Row);
    end;

    procedure ViaTry(var Row: Record "CKK Row")
    begin
        if not TryPost(Row) then
            Error(GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryPost(var Row: Record "CKK Row")
    begin
        PostWithoutCommit(Row);
    end;

    procedure ViaCommitIgnore(var Row: Record "CKK Row")
    begin
        IgnoreHop(Row);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure IgnoreHop(var Row: Record "CKK Row")
    begin
        PostPick(Row);
    end;

    procedure ViaCommitError(var Row: Record "CKK Row")
    begin
        ErrorHop(Row);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure ErrorHop(var Row: Record "CKK Row")
    begin
        PostWithoutCommit(Row);
    end;

    local procedure PostWithoutCommit(var Row: Record "CKK Row")
    var
        Posting: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Spy";
        Success: Boolean;
    begin
        Clear(Posting);
        Posting.SetMode(1, false);
        Success := Posting.Run(Row);
        Spy.Put('result', Format(Success, 0, 9));
        Spy.Put('owner', Posting.OwnerState());
        Spy.Put('end', Posting.EndState());
        Spy.Put('after', Posting.State());
        Clear(Posting);
        Spy.Put('cleared', Posting.State());
    end;
}

table 76046 "NB First"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure Many(var Row: Record "CKK Row")
    begin
        Three(Row);
    end;

    procedure Three(var Row: Record "CKK Row")
    begin
        Two(Row);
    end;

    procedure Two(var Row: Record "CKK Row")
    begin
        One(Row);
    end;

    procedure One(var Row: Record "CKK Row")
    var
        Lib: Codeunit "NB Frame Lib";
    begin
        Lib.PostPick(Row);
    end;

    procedure ToSecond(var Row: Record "CKK Row")
    var
        Second: Record "NB Second";
    begin
        Second.One(Row);
    end;

    procedure Alternate(var Row: Record "CKK Row")
    var
        Second: Record "NB Second";
    begin
        Second.Back(Row);
    end;

    procedure ThroughLibrary(var Row: Record "CKK Row")
    var
        Mid: Codeunit "NB Mid";
    begin
        Mid.ToSecond(Row);
    end;
}

table 76047 "NB Second"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure One(var Row: Record "CKK Row")
    var
        Lib: Codeunit "NB Frame Lib";
    begin
        Lib.PostPick(Row);
    end;

    procedure Back(var Row: Record "CKK Row")
    var
        First: Record "NB First";
    begin
        First.ToSecond(Row);
    end;
}

codeunit 76048 "NB Mid"
{
    procedure ToSecond(var Row: Record "CKK Row")
    begin
        Hop(Row);
    end;

    local procedure Hop(var Row: Record "CKK Row")
    var
        Second: Record "NB Second";
    begin
        Second.One(Row);
    end;
}

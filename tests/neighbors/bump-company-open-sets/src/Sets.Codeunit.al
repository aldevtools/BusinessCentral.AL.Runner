// Sets of Database.CurrentTransactionType in OnCompanyOpenCompleted subscribers. An app of its own: main refuses such a
// company open, so no test of the app would run there.
codeunit 50430 "NB COO Sets Tests"
{
    Subtype = Test;

    // Every OnCompanyOpenCompleted subscriber starts at UpdateNoLocks with nothing started, whatever the one before set and
    // read; after a read that starts nothing each set takes effect, the second and third too.
    [Test]
    procedure Completed_StartsAtUpdateNoLocks_EverySetTakesEffect()
    var
        Sets: Codeunit "NB COO Sets";
    begin
        if not Sets.Seen().Contains('start=UpdateNoLocks first=Browse second=Report third=UpdateNoLocks;') then
            Error('seen: %1', Sets.Seen());
    end;

    // A FindSet that returns a row starts the transaction: started at UpdateNoLocks a set to Update raises.
    [Test]
    procedure Completed_FindSetRow_SetUpdate_Raises()
    var
        Sets: Codeunit "NB COO Sets";
    begin
        if not Sets.Seen().Contains('findset=DB:CannotChangeTransactionType;') then
            Error('seen: %1', Sets.Seen());
    end;

    // A Get that returns a row at UpdateNoLocks starts nothing: the set takes effect.
    [Test]
    procedure Completed_GetAtUpdateNoLocks_SetTakesEffect()
    var
        Sets: Codeunit "NB COO Sets";
    begin
        if not Sets.Seen().Contains('get=Browse;') then
            Error('seen: %1', Sets.Seen());
    end;

    // A Get that returns a row at Browse starts the transaction: a set to Update raises.
    [Test]
    procedure Completed_GetAtBrowse_SetUpdate_Raises()
    var
        Sets: Codeunit "NB COO Sets";
    begin
        if not Sets.Seen().Contains('getbrowse=DB:CannotChangeTransactionType;') then
            Error('seen: %1', Sets.Seen());
    end;

    // A locking ReadIsolation on a temporary record starts nothing: the set takes effect.
    [Test]
    procedure Completed_TemporaryUpdLock_SetTakesEffect()
    var
        Sets: Codeunit "NB COO Sets";
    begin
        if not Sets.Seen().Contains('temp=Report;') then
            Error('seen: %1', Sets.Seen());
    end;
}

table 50443 "NB COO Locked"
{
    fields { field(1; PK; Integer) { } }
    keys { key(K; PK) { } }
}

table 50440 "NB COO Pending"
{
    fields { field(1; PK; Integer) { } }
    keys { key(K; PK) { } }
}

// The row the later subscribers read.
codeunit 50441 "NB COO Pending Writer"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        P: Record "NB COO Pending";
    begin
        P.PK := 1;
        if P.Insert() then;
    end;
}

codeunit 50444 "NB COO Sets"
{
    SingleInstance = true;

    var
        SeenV: Text;

    procedure Seen(): Text
    begin
        exit(SeenV);
    end;

    procedure Add(New: Text)
    begin
        SeenV += New;
    end;
}

// Leaves Browse and a read behind for the next OnCompanyOpenCompleted subscriber.
codeunit 50445 "NB COO Sets Browse"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        L: Record "NB COO Locked";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if L.FindSet() then;
    end;
}

codeunit 50446 "NB COO Sets Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        L: Record "NB COO Locked";
        Sets: Codeunit "NB COO Sets";
    begin
        Sets.Add('start=' + Format(CurrentTransactionType));
        if L.IsEmpty() then;
        CurrentTransactionType(TransactionType::Browse);
        Sets.Add(' first=' + Format(CurrentTransactionType));
        CurrentTransactionType(TransactionType::Report);
        Sets.Add(' second=' + Format(CurrentTransactionType));
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Sets.Add(' third=' + Format(CurrentTransactionType) + ';');
    end;
}

codeunit 50447 "NB COO Sets FindSet"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        P: Record "NB COO Pending";
        Sets: Codeunit "NB COO Sets";
    begin
        P.FindSet();
        asserterror CurrentTransactionType(TransactionType::Update);
        Sets.Add('findset=' + GetLastErrorCode() + ';');
    end;
}

codeunit 50448 "NB COO Sets Get"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        P: Record "NB COO Pending";
        Sets: Codeunit "NB COO Sets";
    begin
        P.Get(1);
        CurrentTransactionType(TransactionType::Browse);
        Sets.Add('get=' + Format(CurrentTransactionType) + ';');
    end;
}

codeunit 50449 "NB COO Sets Get Browse"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        P: Record "NB COO Pending";
        Sets: Codeunit "NB COO Sets";
    begin
        CurrentTransactionType(TransactionType::Browse);
        P.Get(1);
        asserterror CurrentTransactionType(TransactionType::Update);
        Sets.Add('getbrowse=' + GetLastErrorCode() + ';');
    end;
}

codeunit 50450 "NB COO Sets Temporary"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        T: Record "NB COO Locked" temporary;
        Sets: Codeunit "NB COO Sets";
    begin
        T.ReadIsolation := IsolationLevel::UpdLock;
        CurrentTransactionType(TransactionType::Report);
        Sets.Add('temp=' + Format(CurrentTransactionType) + ';');
    end;
}

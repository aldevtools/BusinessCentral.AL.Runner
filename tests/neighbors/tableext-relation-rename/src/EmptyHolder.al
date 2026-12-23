// Renames of tables that "TR Empty Host" relates to only through relations the runner cannot read. The host never holds a
// row, so only the rules that ask for the declared relation, not for rows, can answer.
table 50120 "TR Blank Target" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50121 "TR Short Target" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50122 "TR Two Target" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50123 "TR Time Target" { fields { field(1; At; Time) { } } keys { key(PK; At) { Clustered = true; } } }
table 50124 "TR Date Target" { fields { field(1; Day; Date) { } } keys { key(PK; Day) { Clustered = true; } } }
table 50125 "TR Stale Target"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
table 50126 "TR Blanking Target"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }

    trigger OnRename()
    begin
        Code := '';
    end;
}
// The one readable relation to its target.
table 50127 "TR Two Reader"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "TR Two Target"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50128 "TR Stale Reader"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "TR Stale Target" where(Name = const('N')); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50130 "TR Empty Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y; }
        field(3; BlankRef; Code[20]) { }
        field(4; ShortRef; Code[4]) { }
        field(5; TwoRef; Code[20]) { }
        field(6; TimeRef; Time) { }
        field(7; DateRef; Date) { }
        field(8; StaleRef; Code[20]) { }
        field(9; BlankingRef; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
tableextension 50131 "TR Empty Host Ext" extends "TR Empty Host"
{
    fields
    {
        modify(BlankRef) { TableRelation = if (Kind = const(X)) "TR Target A"; }
        modify(ShortRef) { TableRelation = if (Kind = const(X)) "TR Target A"; }
        modify(TwoRef) { TableRelation = if (Kind = const(X)) "TR Target A"; }
        modify(TimeRef) { TableRelation = if (Kind = const(X)) "TR Other Time"; }
        modify(DateRef) { TableRelation = if (Kind = const(X)) "TR Other Date"; }
        modify(StaleRef) { TableRelation = if (Kind = const(X)) "TR Target A"; }
        modify(BlankingRef) { TableRelation = if (Kind = const(X)) "TR Target A"; }
    }
}
tableextension 50132 "TR Empty Host Ext 2" extends "TR Empty Host"
{
    fields
    {
        modify(BlankRef) { TableRelation = "TR Blank Target"; }
        modify(ShortRef) { TableRelation = "TR Short Target"; }
        modify(TwoRef) { TableRelation = "TR Two Target"; }
        modify(TimeRef) { TableRelation = "TR Time Target"; }
        modify(DateRef) { TableRelation = "TR Date Target"; }
        modify(StaleRef) { TableRelation = "TR Stale Target"; }
        modify(BlankingRef) { TableRelation = "TR Blanking Target"; }
    }
}
table 50133 "TR Other Time" { fields { field(1; At; Time) { } } keys { key(PK; At) { Clustered = true; } } }
table 50134 "TR Other Date" { fields { field(1; Day; Date) { } } keys { key(PK; Day) { Clustered = true; } } }
// The Rename in the OnRun of a guarded Codeunit.Run of a committed row, the shape the two measured errors ask for.
codeunit 50135 "TR Empty Runner"
{
    var
        Stale: Boolean;

    procedure SetStale()
    begin
        Stale := true;
    end;

    trigger OnRun()
    var
        Two: Record "TR Two Target";
        Old: Record "TR Stale Target";
        Other: Record "TR Stale Target";
    begin
        if not Stale then begin
            Two.Get('');
            Two.Rename('X');
            exit;
        end;
        Old.Get('X');
        Other.Get('X');
        Other.Name := 'CHANGED';
        Other.Modify();
        Old.Rename('Y');
    end;
}
codeunit 50136 "TR Empty Holder Tests"
{
    Subtype = Test;

    local procedure RenameBlankTarget(From: Code[20]; "To": Code[20])
    var
        Target: Record "TR Blank Target";
    begin
        Target.DeleteAll();
        Target.Code := From;
        Target.Insert();
        Target.Rename("To");
        Target.Get("To");
    end;

    local procedure RenameShortTarget(From: Code[20]; "To": Code[20])
    var
        Target: Record "TR Short Target";
    begin
        Target.DeleteAll();
        Target.Code := From;
        Target.Insert();
        Target.Rename("To");
        Target.Get("To");
    end;

    // The two renames that pass come first: after a refused test a pass is flagged ran-after-refused-step.
    [Test]
    procedure BothKeysFitTheShortFieldRenames()
    begin
        RenameShortTarget('AB', 'CD');
    end;

    [Test]
    procedure RecordRefRenames()
    var
        Target: Record "TR Blank Target";
        Ref: RecordRef;
    begin
        Target.DeleteAll();
        Target.Code := 'OLD';
        Target.Insert();
        Ref.GetTable(Target);
        Ref.Rename('NEW');
        Target.Get('NEW');
    end;

    [Test]
    procedure KeyFromBlankRefuses()
    begin
        RenameBlankTarget('', 'X');
    end;

    [Test]
    procedure KeyToBlankRefuses()
    begin
        RenameBlankTarget('X', '');
    end;

    [Test]
    procedure NewKeyLongerThanTheFieldRefuses()
    begin
        RenameShortTarget('AB', 'ABCDEFGHIJ');
    end;

    [Test]
    procedure OldKeyLongerThanTheFieldRefuses()
    begin
        RenameShortTarget('ABCDEFGHIJ', 'AB');
    end;

    [Test]
    procedure RecordRefKeyToBlankRefuses()
    var
        Target: Record "TR Blank Target";
        Ref: RecordRef;
    begin
        Target.DeleteAll();
        Target.Code := 'OLD';
        Target.Insert();
        Ref.GetTable(Target);
        Ref.Rename('');
    end;

    [Test]
    procedure TemporaryKeyToBlankRenames()
    var
        Target: Record "TR Blank Target" temporary;
    begin
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('');
        Target.Get('');
    end;

    [Test]
    procedure KeySetToBlankByTriggerRefuses()
    var
        Target: Record "TR Blanking Target";
    begin
        Target.DeleteAll();
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('NEW');
    end;

    [Test]
    procedure ReadableAndUnreadBlankKeyRefuses()
    var
        Target: Record "TR Two Target";
        Runner: Codeunit "TR Empty Runner";
    begin
        Target.DeleteAll();
        Target.Code := '';
        Target.Insert();
        Commit();
        if not Runner.Run() then
            Error('raised: %1', GetLastErrorText());
    end;

    [Test]
    procedure ReadableAndUnreadStaleRecordRefuses()
    var
        Target: Record "TR Stale Target";
        Runner: Codeunit "TR Empty Runner";
    begin
        Target.DeleteAll();
        Target.Code := 'X';
        Target.Name := 'N';
        Target.Insert();
        Commit();
        Runner.SetStale();
        if not Runner.Run() then
            Error('raised: %1', GetLastErrorText());
    end;

    [Test]
    procedure TimeKeySqlRoundsRefuses()
    var
        Target: Record "TR Time Target";
    begin
        Target.DeleteAll();
        Target.At := 100000T;
        Target.Insert();
        Target.Rename(120000T + 1);
    end;

    [Test]
    procedure DateKeySqlCannotHoldRefuses()
    var
        Target: Record "TR Date Target";
    begin
        Target.DeleteAll();
        Target.Day := 20240102D;
        Target.Insert();
        Commit();
        Target.Get(20240102D);
        Target.Rename(17530102D);
    end;
}

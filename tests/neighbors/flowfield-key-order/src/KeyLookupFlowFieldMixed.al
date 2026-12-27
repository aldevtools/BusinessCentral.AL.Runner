// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-setcurrentkey-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own tables 75870 and 75871, test codeunit 75872
// local object: the CalcFormula definitions are what the tests measure; a FlowField in a declared key does not compile (AL0256), so every key is only named in SetCurrentKey.
// Probe (al-runner issue 10555): the row order of FindSet, FindFirst, FindLast and Next(-1) after SetCurrentKey with an Integer or a DateTime Lookup FlowField
//   in a mixed key. Keys named in SetCurrentKey: the Integer lookup (Rank) first, second, after a stored field and after two stored fields; the DateTime lookup (Due)
//   in the same places and before the primary key; both lookups together; each ascending and descending (Ascending(false)). Per cell: what SetCurrentKey answers,
//   CurrentKey, the rows with the FlowField values the loop record holds (no CalcFields; then SetAutoCalcFields on both FlowFields), FindFirst and FindLast,
//   Next(-1) from the last row, the same with a filter on Mark, and with filters on Grp and Seq (fields that are not lookups).
//   Seed: 10 parts over three setup rows and one setup code that does not exist. One part has the lowest value, two parts share the middle value, four parts
//   share the highest value, three parts find no setup row (lookup default: 0 and 0DT); the part ids run against the lookup order.
//   Also: SetAutoCalcFields before SetCurrentKey, a second SetCurrentKey on another lookup, Reset after SetCurrentKey.
// Existing pins: keys-sorting/KeyLookupFlowFieldFirst.al (Boolean, Integer, Text, Date lookup first), keys-sorting/SetCurrentKeyFlowFieldOrder.al and
//   keys-sorting/PwFlowFieldKeyRule.al (count, sum, max, min, exist and a Decimal lookup). No pin had a DateTime lookup or an Integer lookup after a stored field.
// BC versions: 27.5, 28.5, 29.0 (local standalone observation read the same on all three; the corpus CI matrix confirms)

table 75870 "LT FKO Setup"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        field(3; Due; DateTime) { }
    }

    keys { key(PK; "Code") { Clustered = true; } }
}

table 75871 "LT FKO Part"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Grp; Code[10]) { }
        field(4; Seq; Integer) { }
        field(5; Mark; Code[10]) { }
        field(10; Rank; Integer) { FieldClass = FlowField; CalcFormula = lookup("LT FKO Setup".Rank where("Code" = field("Setup Code"))); }
        field(11; Due; DateTime) { FieldClass = FlowField; CalcFormula = lookup("LT FKO Setup".Due where("Code" = field("Setup Code"))); }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByGrpSeq; Grp, Seq) { }
    }
}

codeunit 75872 "LT FKO Order"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Setup rows: S1 rank 30 due 2026-03-03 10:00 (4 parts), S2 rank 10 due 2026-01-01 08:00 (1 part), S3 rank 20 due 2026-02-02 12:00 (2 parts);
    // setup code X does not exist (3 parts: the lookup finds nothing). Ids run against the lookup order.
    local procedure Initialize()
    var
        S: Record "LT FKO Setup";
        P: Record "LT FKO Part";
    begin
        S.DeleteAll();
        P.DeleteAll();
        AddSetup('S1', 30, CreateDateTime(20260303D, 100000T));
        AddSetup('S2', 10, CreateDateTime(20260101D, 080000T));
        AddSetup('S3', 20, CreateDateTime(20260202D, 120000T));
        AddPart(1, 'S1', 'B', 2, 'm1');
        AddPart(2, 'X', 'A', 1, 'm2');
        AddPart(3, 'S3', 'A', 3, 'm1');
        AddPart(4, 'S2', 'B', 1, 'm2');
        AddPart(5, 'S1', 'A', 2, 'm1');
        AddPart(6, 'X', 'B', 3, 'm2');
        AddPart(7, 'S1', 'A', 1, 'm2');
        AddPart(8, 'S3', 'B', 2, 'm1');
        AddPart(9, 'X', 'A', 2, 'm1');
        AddPart(10, 'S1', 'B', 3, 'm2');
    end;

    local procedure AddSetup(SetupCode: Code[10]; Rank: Integer; Due: DateTime)
    var
        S: Record "LT FKO Setup";
    begin
        S."Code" := SetupCode;
        S.Rank := Rank;
        S.Due := Due;
        S.Insert();
    end;

    local procedure AddPart(Id: Integer; SetupCode: Code[10]; Grp: Code[10]; Seq: Integer; Mark: Code[10])
    var
        P: Record "LT FKO Part";
    begin
        P.Id := Id;
        P."Setup Code" := SetupCode;
        P.Grp := Grp;
        P.Seq := Seq;
        P.Mark := Mark;
        P.Insert();
    end;

    [TryFunction]
    local procedure TrySelect(var P: Record "LT FKO Part"; KeyNo: Integer; var Answer: Boolean)
    begin
        case KeyNo of
            1:
                Answer := P.SetCurrentKey(Rank);
            2:
                Answer := P.SetCurrentKey(Rank, Id);
            3:
                Answer := P.SetCurrentKey(Grp, Rank);
            4:
                Answer := P.SetCurrentKey(Grp, Seq, Rank);
            5:
                Answer := P.SetCurrentKey(Rank, Grp);
            6:
                Answer := P.SetCurrentKey(Seq, Rank, Id);
            11:
                Answer := P.SetCurrentKey(Due);
            12:
                Answer := P.SetCurrentKey(Due, Id);
            13:
                Answer := P.SetCurrentKey(Grp, Due);
            14:
                Answer := P.SetCurrentKey(Grp, Seq, Due);
            15:
                Answer := P.SetCurrentKey(Due, Grp);
            16:
                Answer := P.SetCurrentKey(Seq, Due, Id);
            21:
                Answer := P.SetCurrentKey(Rank, Due);
            22:
                Answer := P.SetCurrentKey(Due, Rank);
            else
                Error('unknown key %1', KeyNo);
        end;
    end;

    // Id:Rank/Due of every row in FindSet order, then the ids from FindLast with Next(-1).
    [TryFunction]
    local procedure TryForward(var P: Record "LT FKO Part"; var Result: Text)
    begin
        Result := '';
        if P.FindSet() then
            repeat
                Result += Format(P.Id) + ':' + Value(P) + ' ';
            until P.Next() = 0;
    end;

    [TryFunction]
    local procedure TryBackward(var P: Record "LT FKO Part"; var Result: Text)
    begin
        Result := '';
        if P.FindLast() then
            repeat
                Result += Format(P.Id) + ' ';
            until P.Next(-1) = 0;
    end;

    local procedure Value(var P: Record "LT FKO Part"): Text
    begin
        exit(Format(P.Rank) + '/' + Format(P.Due, 0, '<Month,2><Day,2>-<Hours24,2>'));
    end;

    local procedure Forward(var P: Record "LT FKO Part"): Text
    var
        Result: Text;
    begin
        if TryForward(P, Result) then
            exit(Result);
        Result := 'E after [' + Result + ']: ' + GetLastErrorText() + ' [' + GetLastErrorCode() + ']';
        ClearLastError();
        exit(Result);
    end;

    local procedure Backward(var P: Record "LT FKO Part"): Text
    var
        Result: Text;
    begin
        if TryBackward(P, Result) then
            exit(Result);
        Result := 'E after [' + Result + ']: ' + GetLastErrorText() + ' [' + GetLastErrorCode() + ']';
        ClearLastError();
        exit(Result);
    end;

    local procedure FirstLast(var P: Record "LT FKO Part"): Text
    var
        First: Text;
        Last: Text;
    begin
        if P.FindFirst() then
            First := Format(P.Id) + ':' + Value(P)
        else
            First := 'none';
        if P.FindLast() then
            Last := Format(P.Id) + ':' + Value(P)
        else
            Last := 'none';
        exit('first=' + First + ' last=' + Last);
    end;

    // One cell: the key and the direction; then per read: FindSet order with the FlowField values the loop record holds (no calculation,
    // then SetAutoCalcFields on both FlowFields), FindFirst and FindLast, Next(-1) from the last row, and with filters on other fields.
    local procedure KeyCells(var Observer: Codeunit "Probe Observer"; KeyNo: Integer; Descending: Boolean)
    var
        P: Record "LT FKO Part";
        Answer: Boolean;
    begin
        if not TrySelect(P, KeyNo, Answer) then begin
            Observer.ObserveError('SetCurrentKey');
            exit;
        end;
        Observer.Observe('SetCurrentKey', Format(Answer, 0, 9));
        Observer.Observe('CurrentKey', P.CurrentKey());
        if Descending then
            P.Ascending(false);
        Observer.Observe('FindSet, no calc', Forward(P));
        Observer.Observe('FindFirst and FindLast, no calc', FirstLast(P));
        Observer.Observe('Next(-1) from the last', Backward(P));
        P.SetAutoCalcFields(Rank, Due);
        Observer.Observe('FindSet, SetAutoCalcFields', Forward(P));
        Observer.Observe('FindFirst and FindLast, SetAutoCalcFields', FirstLast(P));
        Observer.Observe('Next(-1) from the last, SetAutoCalcFields', Backward(P));
        P.SetRange(Mark, 'm1');
        Observer.Observe('Mark m1, FindSet', Forward(P));
        Observer.Observe('Mark m1, FindFirst and FindLast', FirstLast(P));
        Observer.Observe('Mark m1, Next(-1) from the last', Backward(P));
        P.SetRange(Mark);
        P.SetRange(Grp, 'A');
        P.SetFilter(Seq, '<3');
        Observer.Observe('Grp A and Seq below 3, FindSet', Forward(P));
        Observer.Observe('Grp A and Seq below 3, FindFirst and FindLast', FirstLast(P));
    end;

    // The order of the calls: SetAutoCalcFields before SetCurrentKey, a second SetCurrentKey on another FlowField, and Reset.
    [Test]
    procedure SetAutoCalcFields_BeforeSetCurrentKey_DateTimeLookup()
    var
        Observer: Codeunit "Probe Observer";
        P: Record "LT FKO Part";
    begin
        Initialize();
        P.SetAutoCalcFields(Rank, Due);
        Observer.Observe('SetCurrentKey', Format(P.SetCurrentKey(Grp, Due), 0, 9));
        Observer.Observe('FindSet', Forward(P));
        Observer.Observe('FindFirst and FindLast', FirstLast(P));
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('FindSet', '2:0/ 9:0/ 3:20/0202-12 5:30/0303-10 7:30/0303-10 6:0/ 4:10/0101-08 8:20/0202-12 1:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast', 'first=2:0/ last=10:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_SecondCallOnOtherLookup_LastWins()
    var
        Observer: Codeunit "Probe Observer";
        P: Record "LT FKO Part";
    begin
        Initialize();
        P.SetAutoCalcFields(Rank, Due);
        Observer.Observe('first key', Format(P.SetCurrentKey(Rank, Id), 0, 9));
        Observer.Observe('first FindSet', Forward(P));
        Observer.Observe('second key', Format(P.SetCurrentKey(Due, Id), 0, 9));
        Observer.Observe('CurrentKey', P.CurrentKey());
        Observer.Observe('second FindSet', Forward(P));
        P.Ascending(false);
        P.SetCurrentKey(Rank, Id);
        Observer.Observe('Ascending(false) then a third key, FindSet', Forward(P));
        Observer.Expect('first key', 'true');
        Observer.Expect('first FindSet', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('second key', 'true');
        Observer.Expect('CurrentKey', 'Due,Id');
        Observer.Expect('second FindSet', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('Ascending(false) then a third key, FindSet', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Verify();
    end;

    [Test]
    procedure Reset_AfterSetCurrentKey_DateTimeLookup()
    var
        Observer: Codeunit "Probe Observer";
        P: Record "LT FKO Part";
    begin
        Initialize();
        P.SetCurrentKey(Due, Id);
        P.Ascending(false);
        P.SetRange(Mark, 'm1');
        P.Reset();
        Observer.Observe('CurrentKey', P.CurrentKey());
        Observer.Observe('FindSet', Forward(P));
        Observer.Expect('CurrentKey', 'Id');
        Observer.Expect('FindSet', '1:0/ 2:0/ 3:0/ 4:0/ 5:0/ 6:0/ 7:0/ 8:0/ 9:0/ 10:0/ ');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankOnly_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 1, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:10/ 3:20/ 8:20/ 1:30/ 5:30/ 7:30/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankOnly_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 1, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank');
        Observer.Expect('FindSet, no calc', '10:30/ 7:30/ 5:30/ 1:30/ 8:20/ 3:20/ 4:10/ 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankId_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 2, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Id');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:10/ 3:20/ 8:20/ 1:30/ 5:30/ 7:30/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankId_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 2, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Id');
        Observer.Expect('FindSet, no calc', '10:30/ 7:30/ 5:30/ 1:30/ 8:20/ 3:20/ 4:10/ 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_GrpRank_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 3, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Rank');
        Observer.Expect('FindSet, no calc', '2:0/ 9:0/ 3:20/ 5:30/ 7:30/ 6:0/ 4:10/ 8:20/ 1:30/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 1 8 4 6 7 5 3 9 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 9:0/ 3:20/0202-12 5:30/0303-10 7:30/0303-10 6:0/ 4:10/0101-08 8:20/0202-12 1:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 1 8 4 6 7 5 3 9 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 5:30/0303-10 8:20/0202-12 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 8 5 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_GrpRank_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 3, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Rank');
        Observer.Expect('FindSet, no calc', '10:30/ 1:30/ 8:20/ 4:10/ 6:0/ 7:30/ 5:30/ 3:20/ 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 9 3 5 7 6 4 8 1 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 1:30/0303-10 8:20/0202-12 4:10/0101-08 6:0/ 7:30/0303-10 5:30/0303-10 3:20/0202-12 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 9 3 5 7 6 4 8 1 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 8:20/0202-12 5:30/0303-10 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 5 8 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_GrpSeqRank_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 4, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Seq,Rank');
        Observer.Expect('FindSet, no calc', '2:0/ 7:30/ 9:0/ 5:30/ 3:20/ 4:10/ 8:20/ 1:30/ 6:0/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 6 1 8 4 3 5 9 7 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 3:20/0202-12 4:10/0101-08 8:20/0202-12 1:30/0303-10 6:0/ 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 6 1 8 4 3 5 9 7 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 5:30/0303-10 3:20/0202-12 8:20/0202-12 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 8 3 5 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=5:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_GrpSeqRank_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 4, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Seq,Rank');
        Observer.Expect('FindSet, no calc', '10:30/ 6:0/ 1:30/ 8:20/ 4:10/ 3:20/ 5:30/ 9:0/ 7:30/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 7 9 5 3 4 8 1 6 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 6:0/ 1:30/0303-10 8:20/0202-12 4:10/0101-08 3:20/0202-12 5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 7 9 5 3 4 8 1 6 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 8:20/0202-12 3:20/0202-12 5:30/0303-10 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 5 3 8 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=5:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankGrp_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 5, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Grp');
        Observer.Expect('FindSet, no calc', '2:0/ 9:0/ 6:0/ 4:10/ 3:20/ 8:20/ 5:30/ 7:30/ 1:30/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 1 7 5 8 3 4 6 9 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 9:0/ 6:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 5:30/0303-10 7:30/0303-10 1:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 1 7 5 8 3 4 6 9 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 5:30/0303-10 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 5 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_RankGrp_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 5, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Grp');
        Observer.Expect('FindSet, no calc', '10:30/ 1:30/ 7:30/ 5:30/ 8:20/ 3:20/ 4:10/ 6:0/ 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 9 6 4 3 8 5 7 1 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 1:30/0303-10 7:30/0303-10 5:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 6:0/ 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 9 6 4 3 8 5 7 1 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 5:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 5 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_SeqRankId_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 6, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Seq,Rank,Id');
        Observer.Expect('FindSet, no calc', '2:0/ 4:10/ 7:30/ 9:0/ 8:20/ 1:30/ 5:30/ 6:0/ 3:20/ 10:30/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/');
        Observer.Expect('Next(-1) from the last', '10 3 6 5 1 8 9 7 4 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 4:10/0101-08 7:30/0303-10 9:0/ 8:20/0202-12 1:30/0303-10 5:30/0303-10 6:0/ 3:20/0202-12 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 3 6 5 1 8 9 7 4 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 8:20/0202-12 1:30/0303-10 5:30/0303-10 3:20/0202-12 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=3:20/0202-12');
        Observer.Expect('Mark m1, Next(-1) from the last', '3 5 1 8 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=5:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_IntegerLookup_SeqRankId_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 6, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Seq,Rank,Id');
        Observer.Expect('FindSet, no calc', '10:30/ 3:20/ 6:0/ 5:30/ 1:30/ 8:20/ 9:0/ 7:30/ 4:10/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/ last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 4 7 9 8 1 5 6 3 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 3:20/0202-12 6:0/ 5:30/0303-10 1:30/0303-10 8:20/0202-12 9:0/ 7:30/0303-10 4:10/0101-08 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 4 7 9 8 1 5 6 3 10 ');
        Observer.Expect('Mark m1, FindSet', '3:20/0202-12 5:30/0303-10 1:30/0303-10 8:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=3:20/0202-12 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 8 1 5 3 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=5:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueOnly_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 11, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:0/0101-08 3:0/0202-12 8:0/0202-12 1:0/0303-10 5:0/0303-10 7:0/0303-10 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueOnly_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 11, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 7:0/0303-10 5:0/0303-10 1:0/0303-10 8:0/0202-12 3:0/0202-12 4:0/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueId_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 12, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Id');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:0/0101-08 3:0/0202-12 8:0/0202-12 1:0/0303-10 5:0/0303-10 7:0/0303-10 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueId_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 12, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Id');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 7:0/0303-10 5:0/0303-10 1:0/0303-10 8:0/0202-12 3:0/0202-12 4:0/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_GrpDue_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 13, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Due');
        Observer.Expect('FindSet, no calc', '2:0/ 9:0/ 3:0/0202-12 5:0/0303-10 7:0/0303-10 6:0/ 4:0/0101-08 8:0/0202-12 1:0/0303-10 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 1 8 4 6 7 5 3 9 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 9:0/ 3:20/0202-12 5:30/0303-10 7:30/0303-10 6:0/ 4:10/0101-08 8:20/0202-12 1:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 1 8 4 6 7 5 3 9 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 5:30/0303-10 8:20/0202-12 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 8 5 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_GrpDue_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 13, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Due');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 1:0/0303-10 8:0/0202-12 4:0/0101-08 6:0/ 7:0/0303-10 5:0/0303-10 3:0/0202-12 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 9 3 5 7 6 4 8 1 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 1:30/0303-10 8:20/0202-12 4:10/0101-08 6:0/ 7:30/0303-10 5:30/0303-10 3:20/0202-12 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 9 3 5 7 6 4 8 1 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 8:20/0202-12 5:30/0303-10 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 5 8 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_GrpSeqDue_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 14, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Seq,Due');
        Observer.Expect('FindSet, no calc', '2:0/ 7:0/0303-10 9:0/ 5:0/0303-10 3:0/0202-12 4:0/0101-08 8:0/0202-12 1:0/0303-10 6:0/ 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 6 1 8 4 3 5 9 7 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 3:20/0202-12 4:10/0101-08 8:20/0202-12 1:30/0303-10 6:0/ 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 6 1 8 4 3 5 9 7 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 5:30/0303-10 3:20/0202-12 8:20/0202-12 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 8 3 5 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=5:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_GrpSeqDue_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 14, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Grp,Seq,Due');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 6:0/ 1:0/0303-10 8:0/0202-12 4:0/0101-08 3:0/0202-12 5:0/0303-10 9:0/ 7:0/0303-10 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 7 9 5 3 4 8 1 6 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 6:0/ 1:30/0303-10 8:20/0202-12 4:10/0101-08 3:20/0202-12 5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 7 9 5 3 4 8 1 6 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 8:20/0202-12 3:20/0202-12 5:30/0303-10 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 5 3 8 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=5:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueGrp_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 15, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Grp');
        Observer.Expect('FindSet, no calc', '2:0/ 9:0/ 6:0/ 4:0/0101-08 3:0/0202-12 8:0/0202-12 5:0/0303-10 7:0/0303-10 1:0/0303-10 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 1 7 5 8 3 4 6 9 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 9:0/ 6:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 5:30/0303-10 7:30/0303-10 1:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 1 7 5 8 3 4 6 9 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 5:30/0303-10 1:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=1:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '1 5 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_DueGrp_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 15, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Grp');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 1:0/0303-10 7:0/0303-10 5:0/0303-10 8:0/0202-12 3:0/0202-12 4:0/0101-08 6:0/ 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 9 6 4 3 8 5 7 1 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 1:30/0303-10 7:30/0303-10 5:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 6:0/ 9:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 9 6 4 3 8 5 7 1 10 ');
        Observer.Expect('Mark m1, FindSet', '1:30/0303-10 5:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=1:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 5 1 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_SeqDueId_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 16, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Seq,Due,Id');
        Observer.Expect('FindSet, no calc', '2:0/ 4:0/0101-08 7:0/0303-10 9:0/ 8:0/0202-12 1:0/0303-10 5:0/0303-10 6:0/ 3:0/0202-12 10:0/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:0/0303-10');
        Observer.Expect('Next(-1) from the last', '10 3 6 5 1 8 9 7 4 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 4:10/0101-08 7:30/0303-10 9:0/ 8:20/0202-12 1:30/0303-10 5:30/0303-10 6:0/ 3:20/0202-12 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 3 6 5 1 8 9 7 4 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 8:20/0202-12 1:30/0303-10 5:30/0303-10 3:20/0202-12 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=3:20/0202-12');
        Observer.Expect('Mark m1, Next(-1) from the last', '3 5 1 8 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 7:30/0303-10 9:0/ 5:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=5:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_DateTimeLookup_SeqDueId_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 16, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Seq,Due,Id');
        Observer.Expect('FindSet, no calc', '10:0/0303-10 3:0/0202-12 6:0/ 5:0/0303-10 1:0/0303-10 8:0/0202-12 9:0/ 7:0/0303-10 4:0/0101-08 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:0/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 4 7 9 8 1 5 6 3 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 3:20/0202-12 6:0/ 5:30/0303-10 1:30/0303-10 8:20/0202-12 9:0/ 7:30/0303-10 4:10/0101-08 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 4 7 9 8 1 5 6 3 10 ');
        Observer.Expect('Mark m1, FindSet', '3:20/0202-12 5:30/0303-10 1:30/0303-10 8:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=3:20/0202-12 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 8 1 5 3 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '5:30/0303-10 9:0/ 7:30/0303-10 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=5:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_TwoLookups_RankDue_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 21, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Due');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_TwoLookups_RankDue_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 21, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Rank,Due');
        Observer.Expect('FindSet, no calc', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_TwoLookups_DueRank_Ascending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 22, false);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Rank');
        Observer.Expect('FindSet, no calc', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '2:0/ 6:0/ 9:0/ 4:10/0101-08 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 7:30/0303-10 10:30/0303-10 ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=2:0/ last=10:30/0303-10');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '10 7 5 1 8 3 4 9 6 2 ');
        Observer.Expect('Mark m1, FindSet', '9:0/ 3:20/0202-12 8:20/0202-12 1:30/0303-10 5:30/0303-10 ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=9:0/ last=5:30/0303-10');
        Observer.Expect('Mark m1, Next(-1) from the last', '5 1 8 3 9 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '2:0/ 9:0/ 5:30/0303-10 7:30/0303-10 ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=2:0/ last=7:30/0303-10');
        Observer.Verify();
    end;

    [Test]
    procedure SetCurrentKey_TwoLookups_DueRank_Descending()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        KeyCells(Observer, 22, true);
        Observer.Expect('SetCurrentKey', 'true');
        Observer.Expect('CurrentKey', 'Due,Rank');
        Observer.Expect('FindSet, no calc', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, no calc', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('FindSet, SetAutoCalcFields', '10:30/0303-10 7:30/0303-10 5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 4:10/0101-08 9:0/ 6:0/ 2:0/ ');
        Observer.Expect('FindFirst and FindLast, SetAutoCalcFields', 'first=10:30/0303-10 last=2:0/');
        Observer.Expect('Next(-1) from the last, SetAutoCalcFields', '2 6 9 4 3 8 1 5 7 10 ');
        Observer.Expect('Mark m1, FindSet', '5:30/0303-10 1:30/0303-10 8:20/0202-12 3:20/0202-12 9:0/ ');
        Observer.Expect('Mark m1, FindFirst and FindLast', 'first=5:30/0303-10 last=9:0/');
        Observer.Expect('Mark m1, Next(-1) from the last', '9 3 8 1 5 ');
        Observer.Expect('Grp A and Seq below 3, FindSet', '7:30/0303-10 5:30/0303-10 9:0/ 2:0/ ');
        Observer.Expect('Grp A and Seq below 3, FindFirst and FindLast', 'first=7:30/0303-10 last=2:0/');
        Observer.Verify();
    end;

}

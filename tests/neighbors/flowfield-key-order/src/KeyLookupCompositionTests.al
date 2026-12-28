// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-find-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the objects of KeyLookupFlowFieldComposition.al, test codeunit 71607
// Probe (al-runner 10555): walks of keys that mix lookup and stored fields, Find('=>') and its siblings, a filter on the
//   primary key moved between two reads, writes with a Delete in their trigger, SetTable onto a record that has the key, and
//   reads while the lookup source may not be read; which lookup fields a find fills when its filter leaves one primary key,
//   on a Record and a RecordRef, and where Next and a second Find go from there.
// BC versions: measured on a local BC 28.5 only.
codeunit 71607 "REC KLC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC KLC Data";

    local procedure Walks(KeyName: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('rec', Data.Walk(1, KeyName, 0));
        Observer.Observe('ref', Data.Walk(2, KeyName, 0));
        Observer.Expect('rec', Expected);
        Observer.Expect('ref', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Walk_No_Code()
    begin
        Walks('No,Code', '7 8 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 8 7 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
    end;

    [Test]
    procedure Walk_Code_Stored()
    begin
        Walks('Code,Stored', '8 7 10 2 4 3 1 6 5 9 / 9 5 6 1 3 4 2 10 7 8 / [9 G2,,,0,,0,0] / 5 6 1 3 4 2 10 7 8');
    end;

    [Test]
    procedure Walk_Code_Second()
    begin
        Walks('Code,Second', '7 8 10 2 4 3 1 9 5 6 / 6 5 9 1 3 4 2 10 8 7 / [9 G2,A-1,,0,,0,0] 5 6 / 1 3 4 2 10 8 7');
    end;

    [Test]
    procedure Walk_Second_Code()
    begin
        Walks('Second,Code', '7 8 10 4 3 1 9 2 5 6 / 6 5 2 9 1 3 4 10 8 7 / [9 G2,A-1,,0,,0,0] 2 5 6 / 1 3 4 10 8 7');
    end;

    [Test]
    procedure Walk_No_Code_Time()
    begin
        Walks('No,Code,Time', '8 7 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 7 8 / [9 G2,,,5,2026-01-06,0,0] 10 / 6 5 4 1 3 2 7 8');
    end;

    [Test]
    procedure Walk_No_Stored_Code()
    begin
        Walks('No,Stored,Code', '8 7 2 1 3 4 6 5 9 10 / 10 9 5 6 4 3 1 2 7 8 / [9 G2,,,5,,0,0] 10 / 5 6 4 3 1 2 7 8');
    end;

    [Test]
    procedure Walk_No_Second_Stored_Code()
    begin
        Walks('No,Second,Stored,Code', '8 7 3 1 2 4 9 6 5 10 / 10 5 6 9 4 2 1 3 7 8 / [9 G2,A-1,,5,,0,0] 6 5 10 / 4 2 1 3 7 8');
    end;

    [Test]
    procedure Walk_Text_Second()
    begin
        Walks('Text,Second', '7 8 10 2 4 3 1 9 5 6 / 6 5 9 1 3 4 2 10 8 7 / [9 ,A-1,G2,0,,0,0] 5 6 / 1 3 4 2 10 8 7');
    end;

    [Test]
    procedure Walk_Flag_Amount_Text()
    begin
        Walks('Flag,Amount,Text', '8 7 2 3 1 4 5 6 9 10 / 10 9 6 5 4 1 3 2 7 8 / [9 ,,G2,0,,1,5.5] 10 / 6 5 4 1 3 2 7 8');
    end;

    [Test]
    procedure Walk_Stored_Time()
    begin
        Walks('Stored,Time', '2 4 6 10 8 1 5 9 7 3 / 3 7 9 5 1 8 10 6 4 2 / [9 ,,,0,2026-01-06,0,0] 7 3 / 5 1 8 10 6 4 2');
    end;

    [Test]
    procedure Walk_Directions()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('no desc', Data.Walk(1, 'No,Code', 13));
        Observer.Observe('code desc', Data.Walk(1, 'No,Code', 10));
        Observer.Observe('all desc', Data.Walk(1, 'No,Code', -1));
        Observer.Expect('no desc', '10 4 5 6 9 2 3 1 7 8 / 8 7 1 3 2 9 6 5 4 10 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Expect('code desc', '7 8 1 3 2 5 6 9 4 10 / 10 4 9 6 5 2 3 1 8 7 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Expect('all desc', '10 9 6 5 4 1 3 2 8 7 / 7 8 2 3 1 4 5 6 9 10 / [9 G2,,,5,,0,0] 10 / 6 5 4 1 3 2 8 7');
        Observer.Verify();
    end;

    local procedure Finds(Carrier: Integer; KeyName: Text; Which: Text; NoFilter: Text; Inside: Text; Blank: Text; Outside: Text; Changed: Text; ChangedInside: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('none', Data.FindFrom(Carrier, KeyName, Which, 5, '-', ''));
        Observer.Observe('inside', Data.FindFrom(Carrier, KeyName, Which, 5, 'G2', ''));
        if Blank <> '' then
            Observer.Observe('blank', Data.FindFrom(Carrier, KeyName, Which, 7, '', ''));
        Observer.Observe('outside', Data.FindFrom(Carrier, KeyName, Which, 1, 'G2', ''));
        Observer.Observe('changed', Data.FindFrom(Carrier, KeyName, Which, 5, '-', 'A1'));
        Observer.Observe('changed inside', Data.FindFrom(Carrier, KeyName, Which, 5, 'G2', 'A1'));
        Observer.Expect('none', NoFilter);
        Observer.Expect('inside', Inside);
        if Blank <> '' then
            Observer.Expect('blank', Blank);
        Observer.Expect('outside', Outside);
        Observer.Expect('changed', Changed);
        Observer.Expect('changed inside', ChangedInside);
        Observer.Verify();
    end;

    // The row whose lookup is blank itself, on its own.
    local procedure FindsBlankRow(Carrier: Integer; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('blank', Data.FindFrom(Carrier, 'Code', '=', 7, '', ''));
        Observer.Expect('blank', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure Find_Rec_EqualGreater()
    begin
        Finds(1, 'Code', '=>', '1 5 G2 0: 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9', '1 6 G2 0: 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_Code_EqualGreater()
    begin
        Finds(2, 'Code', '=>', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_Code_EqualLess()
    begin
        Finds(2, 'Code', '=<', '0 5  0: 7 8 10 2 4 3 1 5 6 9', '0 5  0: 5 6 9', '1 7  0: 8', '0 1  0: 5 6 9',
            '0 5  0: 7 8 10 2 4 5 3 1 6 9', '0 5  0: 6 9');
    end;

    [Test]
    procedure Find_Ref_Code_All()
    begin
        Finds(2, 'Code', '=><', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    [Test]
    procedure Find_Ref_No_EqualGreater()
    begin
        Finds(2, 'No', '=>', '1 7  0: 8 1 2 3 4 5 6 9 10', '1 5  5: 6 9', '1 7  0: 8', '1 5  5: 6 9',
            '1 7  0: 8 1 2 3 4 5 6 9 10', '1 6  5: 9');
    end;

    [Test]
    procedure Find_Ref_No_EqualLess()
    begin
        Finds(2, 'No', '=<', '0 5  0: 7 8 1 2 3 4 5 6 9 10', '0 5  0: 5 6 9', '1 7  0: 8', '0 1  0: 5 6 9',
            '0 5  0: 7 8 1 2 3 4 5 6 9 10', '0 5  0: 6 9');
    end;

    [Test]
    procedure Find_GetTable_Code_EqualGreater()
    begin
        Finds(3, 'Code', '=>', '1 7  0: 8 10 2 4 3 1 5 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '1 5 G2 0: 6 9',
            '1 7  0: 8 10 2 4 5 3 1 6 9', '1 6 G2 0: 9');
    end;

    local procedure Moves(KeyName: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        Observer.Observe('1>2', Data.Moved(KeyName, 1, '2'));
        Observer.Observe('2>1', Data.Moved(KeyName, 2, '1'));
        Observer.Observe('1>3', Data.Moved(KeyName, 1, '3'));
        Observer.Observe('2>3', Data.Moved(KeyName, 2, '3'));
        Observer.Observe('4>3', Data.Moved(KeyName, 4, '3'));
        Observer.Observe('3>4', Data.Moved(KeyName, 3, '4'));
        Observer.Observe('4>2', Data.Moved(KeyName, 4, '2'));
        Observer.Observe('1>234', Data.Moved(KeyName, 1, '2|3|4'));
        Observer.Observe('3>1245', Data.Moved(KeyName, 3, '1|2|4|5'));
        Observer.Expect('1>2', '1:2 0:1 ');
        Observer.Expect('2>1', '1:1 0:2 ');
        Observer.Expect('1>3', '1:3 0:1 ');
        Observer.Expect('2>3', '1:3 0:2 ');
        Observer.Expect('4>3', '1:3 0:4 ');
        Observer.Expect('3>4', '1:4 0:3 ');
        Observer.Expect('4>2', '1:2 0:4 ');
        Observer.Expect('1>234', '1:2 0:1 ');
        Observer.Expect('3>1245', '1:2 0:3 ');
        Observer.Verify();
    end;

    [Test]
    procedure Moved_Text()
    begin
        Moves('Text');
    end;

    [Test]
    procedure Moved_Code()
    begin
        Moves('Code');
    end;

    local procedure Writes(KeyName: Text; Method: Text; NoDelete: Text; Deleted: Text; DeletedRunTrigger: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('none', Data.Write(KeyName, Method, 0));
        Observer.Observe('Delete()', Data.Write(KeyName, Method, 1));
        Observer.Observe('Delete(false)', Data.Write(KeyName, Method, 2));
        Observer.Observe('Delete(true)', Data.Write(KeyName, Method, 3));
        Observer.Expect('none', NoDelete);
        Observer.Expect('Delete()', Deleted);
        Observer.Expect('Delete(false)', Deleted);
        Observer.Expect('Delete(true)', DeletedRunTrigger);
        Observer.Verify();
    end;

    [Test]
    procedure Write_Code_Validate()
    begin
        Writes('Code', 'Validate', '4 4 stored=9 rows=1  next 3 1 5 6 9',
            '4 4 stored=9 rows=0 event 0 4 Group Code;deleted 1; next 3 1 5 6 9',
            '4 4 stored=9 rows=0 OnDelete 4 Group Code;event 1 4 Group Code;deleted 1; next 3 1 5 6 9');
    end;

    [Test]
    procedure Write_Code_Modify()
    var
        Gone: Text;
    begin
        Gone := 'The REC KLC Line does not exist. Identification fields and values: Id=''4''';
        Writes('Code', 'Modify', '4 4 stored=9 rows=1  next 3 1 5 6 9', Gone, Gone);
    end;

    [Test]
    procedure Write_Time_Validate()
    begin
        Writes('Time', 'Validate', '3 3 stored=9 rows=1  next 4 5 6 9 10',
            '3 3 stored=9 rows=0 event 0 3 Group Time;deleted 1; next 4 5 6 9 10',
            '3 3 stored=9 rows=0 OnDelete 3 Group Time;event 1 3 Group Time;deleted 1; next 4 5 6 9 10');
    end;

    [Test]
    procedure Write_Time_Modify()
    var
        Gone: Text;
    begin
        Gone := 'The REC KLC Line does not exist. Identification fields and values: Id=''3''';
        Writes('Time', 'Modify', '3 3 stored=9 rows=1  next 4 5 6 9 10', Gone, Gone);
    end;

    local procedure Replaces(Source: Text; Deleted: Text; Modified: Text; Inserted: Text; Validated: Text)
    var
        Observer: Codeunit "Probe Observer";
        Marked: Integer;
        Action: Text;
    begin
        foreach Action in 'Delete,Modify,Insert,Validate'.Split(',') do
            for Marked := 0 to 2 do begin
                Observer.Observe(Action + Format(Marked), Data.Replace(Marked, Source, Action));
                case Action of
                    'Delete':
                        Observer.Expect(Action + Format(Marked), Deleted);
                    'Modify':
                        Observer.Expect(Action + Format(Marked), Modified);
                    'Insert':
                        Observer.Expect(Action + Format(Marked), Inserted);
                    'Validate':
                        Observer.Expect(Action + Format(Marked), Validated);
                end;
            end;
        Observer.Verify();
    end;

    [Test]
    procedure Replace_PrimaryKey()
    begin
        Replaces('PK', 'Id 4  1 OnDelete 4 Id;event 1 4 Id; rows=9 next 5 6 7 8 9 10', 'Id 4  1 rows=10 next 5 6 7 8 9 10',
            'Id 4  1 rows=11 next', 'Id 4   rows=10 next 5 6 7 8 9 10');
    end;

    [Test]
    procedure Replace_View()
    begin
        Replaces('View', 'Group Code 2 A_1 1 OnDelete 2 Group Code;event 1 2 Group Code; rows=9 next 4 3 1 5 6 9',
            'Group Code 2 A_1 1 rows=10 next 4 3 1 5 6 9', 'Group Code 2 A_1 1 rows=11 next 4 3 1 5 6 9',
            'Group Code 2 A_1  rows=10 next 4 3 1 5 6 9');
    end;

    [Test]
    procedure Replace_GetTable()
    begin
        Replaces('GetTable', 'Group Code 2 A_1 1 OnDelete 2 Group Code;event 1 2 Group Code; rows=9 next 4 3 1 5 6 9',
            'Group Code 2 A_1 1 rows=10 next 4 3 1 5 6 9', 'Group Code 2 A_1 1 rows=11 next 4 3 1 5 6 9',
            'Group Code 2 A_1  rows=10 next 4 3 1 5 6 9');
    end;

    local procedure DeniedAll(FilterOn: Text; FromRow: Integer; Counted: Text; Empty: Text; FindSetRow: Text; FindLastRow: Text; NextRow: Text; Equal: Text; EqualGreater: Text; Greater: Text; Less: Text; First: Text)
    var
        Observer: Codeunit "Probe Observer";
        Which: Text;
    begin
        foreach Which in 'Count,IsEmpty,FindSet,FindLast,Next,=,=>,>,<,-'.Split(',') do
            Observer.Observe(Which, Data.Denied(Which, FilterOn, FromRow));
        Observer.Expect('Count', Counted);
        Observer.Expect('IsEmpty', Empty);
        Observer.Expect('FindSet', FindSetRow);
        Observer.Expect('FindLast', FindLastRow);
        Observer.Expect('Next', NextRow);
        Observer.Expect('=', Equal);
        Observer.Expect('=>', EqualGreater);
        Observer.Expect('>', Greater);
        Observer.Expect('<', Less);
        Observer.Expect('-', First);
        Observer.Verify();
    end;

    [Test]
    procedure Denied_NoFilter()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('-', 5, '10 5 G2 0', '0 5 G2 0', '1 7  0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '1 1 AB 0',
            '1 7  0');
    end;

    [Test]
    procedure Denied_KeyFilter_Inside()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('Code', 5, '3 5 G2 0', '0 5 G2 0', '1 5 G2 0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '0 5 G2 0',
            '1 5 G2 0');
    end;

    [Test]
    procedure Denied_KeyFilter_Outside()
    begin
        DeniedAll('Code', 1, '3 1 AB 0', '0 1 AB 0', '1 5 G2 0', '1 9 G2 0', '1 5 G2 0', '0 1 AB 0', '1 5 G2 0', '1 5 G2 0',
            '0 1 AB 0', '1 5 G2 0');
    end;

    [Test]
    procedure Denied_OtherFilter()
    var
        Denied: Text;
    begin
        Denied := 'ERR DB:ClientReadDenied 5  0';
        DeniedAll('No', 5, '4 5 G2 0', '0 5 G2 0', '1 4 A1 0', '1 9 G2 0', '1 6 G2 0', Denied, Denied, '1 6 G2 0', '1 4 A1 0',
            '1 4 A1 0');
    end;

    // Which lookup fields a find fills when its filter leaves one primary key, and where Next goes from there.
    local procedure Show(var L: Record "REC KLC Line"): Text
    begin
        exit(Format(L.Id) + '[' + L."Group Code" + ',' + L."Group Text" + ',' + Format(L."Group No.") + ']');
    end;

    local procedure One(KeyName: Text; Which: Text; IdFilter: Text; AfterFilter: Boolean) Result: Text
    var
        L: Record "REC KLC Line";
        Ref: RecordRef;
        Way: Integer;
    begin
        for Way := 1 to 2 do begin
            Clear(L);
            Result += Read(L, KeyName, Which, IdFilter);
            if AfterFilter then
                L.SetRange(Id);
            Result += ' ' + Show(L) + ' ' + Format(L.Next(3 - 2 * Way)) + ':' + Show(L) + ' ';
        end;
        Open(Ref, KeyName, false);
        Ref.Field(1).SetFilter(IdFilter);
        if Which = 'FindLast' then
            Ref.FindLast()
        else
            Ref.FindFirst();
        Result += 'ref ' + ShowRef(Ref);
    end;

    local procedure Read(var L: Record "REC KLC Line"; KeyName: Text; Which: Text; IdFilter: Text): Text
    begin
        SetKey(L, KeyName);
        L.SetFilter(Id, IdFilter);
        case Which of
            'FindFirst':
                L.FindFirst();
            'FindLast':
                L.FindLast();
            'FindSet':
                L.FindSet();
            '-':
                L.Find('-');
            '+':
                L.Find('+');
            'Next':
                L.Next();
        end;
    end;

    local procedure SetKey(var L: Record "REC KLC Line"; KeyName: Text)
    begin
        case KeyName of
            'Code':
                L.SetCurrentKey("Group Code");
            'Text':
                L.SetCurrentKey("Group Text");
            'No':
                L.SetCurrentKey("Group No.");
        end;
    end;

    // First: what FindFirst and the filters 3|3 and 3&3 show; Others: FindLast, FindSet, Find('-') and Find('+');
    // Range: 3..3; Pair: 3..4 and 3|4; Above: >9; Eight: 8.
    local procedure Shapes(KeyName: Text; AfterFilter: Boolean; First: Text; Others: Text; Stepped: Text; Range: Text; Pair: Text; Above: Text; Eight: Text)
    var
        Observer: Codeunit "Probe Observer";
        Which: Text;
        IdFilter: Text;
    begin
        Data.Initialize();
        foreach Which in 'FindFirst,FindLast,FindSet,-,+,Next'.Split(',') do
            Observer.Observe(Which, One(KeyName, Which, '3', AfterFilter));
        foreach IdFilter in '3..3,3..4,3|4,3|3,3&3,>9,8'.Split(',') do
            Observer.Observe(IdFilter, One(KeyName, 'FindFirst', IdFilter, AfterFilter));
        Observer.Expect('FindFirst', First);
        Observer.Expect('FindLast', Others);
        Observer.Expect('FindSet', Others);
        Observer.Expect('-', Others);
        Observer.Expect('+', Others);
        Observer.Expect('Next', Stepped);
        Observer.Expect('3..3', Range);
        Observer.Expect('3..4', Pair);
        Observer.Expect('3|4', Pair);
        Observer.Expect('3|3', First);
        Observer.Expect('3&3', First);
        Observer.Expect('>9', Above);
        Observer.Expect('8', Eight);
        Observer.Verify();
    end;

    [Test]
    procedure Single_Code()
    begin
        Shapes('Code', false,
            ' 3[,,0] 1:3[A-1,,0]  3[,,0] 0:3[,,0] ref 3[,,0]',
            ' 3[,,0] 0:3[,,0]  3[,,0] 0:3[,,0] ref 3[,,0]',
            ' 3[A-1,,0] 0:3[A-1,,0]  3[A-1,,0] 0:3[A-1,,0] ref 3[,,0]',
            ' 3[A-1,,0] 0:3[A-1,,0]  3[A-1,,0] 0:3[A-1,,0] ref 3[A-1,,0]',
            ' 4[A1,,0] 1:3[A-1,,0]  4[A1,,0] 0:4[A1,,0] ref 4[A1,,0]',
            ' 10[10,,0] 0:10[10,,0]  10[10,,0] 0:10[10,,0] ref 10[10,,0]',
            ' 8[,,0] 0:8[,,0]  8[,,0] 0:8[,,0] ref 8[,,0]');
    end;

    [Test]
    procedure Single_Code_FilterRemoved()
    var
        Same: Text;
    begin
        Same := ' 3[,,0] 1:7[,,0]  3[,,0] 0:3[,,0] ref 3[,,0]';
        Shapes('Code', true, Same, Same,
            ' 3[A-1,,0] 1:1[AB,,0]  3[A-1,,0] -1:4[A1,,0] ref 3[,,0]',
            ' 3[A-1,,0] 1:1[AB,,0]  3[A-1,,0] -1:4[A1,,0] ref 3[A-1,,0]',
            ' 4[A1,,0] 1:3[A-1,,0]  4[A1,,0] -1:2[A_1,,0] ref 4[A1,,0]',
            ' 10[10,,0] 1:2[A_1,,0]  10[10,,0] -1:8[,,0] ref 10[10,,0]',
            ' 8[,,0] 1:10[10,,0]  8[,,0] -1:7[,,0] ref 8[,,0]');
    end;

    [Test]
    procedure Single_Text_FilterRemoved()
    var
        Same: Text;
    begin
        Same := ' 3[,,0] 1:7[,,0]  3[,,0] 0:3[,,0] ref 3[,,0]';
        Shapes('Text', true, Same, Same,
            ' 3[,A-1,0] 1:1[,AB,0]  3[,A-1,0] -1:4[,A1,0] ref 3[,,0]',
            ' 3[,A-1,0] 1:1[,AB,0]  3[,A-1,0] -1:4[,A1,0] ref 3[,A-1,0]',
            ' 4[,A1,0] 1:3[,A-1,0]  4[,A1,0] -1:2[,A_1,0] ref 4[,A1,0]',
            ' 10[,10,0] 1:2[,A_1,0]  10[,10,0] -1:8[,,0] ref 10[,10,0]',
            ' 8[,,0] 1:10[,10,0]  8[,,0] -1:7[,,0] ref 8[,,0]');
    end;

    [Test]
    procedure Single_No_FilterRemoved()
    var
        Same: Text;
        Found: Text;
    begin
        Same := ' 3[,,0] 1:7[,,0]  3[,,0] 0:3[,,0] ref 3[,,0]';
        Found := ' 3[,,2] 1:4[,,5]  3[,,2] -1:2[,,2] ref 3[,,2]';
        Shapes('No', true, Same, Same,
            ' 3[,,2] 1:4[,,5]  3[,,2] -1:2[,,2] ref 3[,,0]',
            Found, Found,
            ' 10[,,30] 0:10[,,30]  10[,,30] -1:9[,,5] ref 10[,,30]',
            ' 8[,,0] 1:1[,,2]  8[,,0] -1:7[,,0] ref 8[,,0]');
    end;

    // The other shapes: a filter on the lookup beside it, a stored filter that leaves one row, two lookups in the key, a
    // filter group, and a change of the filter after a walk.
    [Test]
    procedure Single_Others()
    var
        L: Record "REC KLC Line";
        Observer: Codeunit "Probe Observer";
    begin
        Data.Initialize();
        L.SetCurrentKey("Group Code");
        L.SetRange(Id, 3);
        L.SetRange("Group Code", 'A-1');
        L.FindFirst();
        Observer.Observe('with lookup filter', Show(L));
        Clear(L);
        L.SetCurrentKey("Group Code");
        L.SetRange("Source Line No.", 30);
        L.FindFirst();
        Observer.Observe('stored filter', Show(L));
        Clear(L);
        L.SetCurrentKey("Group Text", "Group No.", Stored);
        L.SetRange(Id, 3);
        L.FindFirst();
        Observer.Observe('two lookups', Show(L));
        Clear(L);
        L.SetCurrentKey(Stored, "Group Code");
        L.SetRange(Id, 3);
        L.FindFirst();
        Observer.Observe('stored first', Show(L));
        Clear(L);
        L.SetCurrentKey("Group Code");
        L.FilterGroup(2);
        L.SetRange(Id, 3);
        L.FilterGroup(0);
        L.FindFirst();
        Observer.Observe('filter group 2', Show(L));
        Clear(L);
        L.SetCurrentKey("Group Code");
        L.FindFirst();
        L.Next(4);
        Observer.Observe('walk', Show(L));
        L.SetRange(Id, 1);
        Observer.Observe('walk, filter', Show(L));
        Observer.Observe('walk, filter, Next', Format(L.Next()) + Show(L));
        Observer.Observe('Next back', Format(L.Next(-1)) + Show(L));
        L.SetRange(Id);
        Observer.Observe('unfiltered Next', Format(L.Next()) + Show(L));
        Clear(L);
        L.SetCurrentKey("Group Code");
        L.SetRange(Id, 5);
        L.Get(5);
        Observer.Observe('Get inside', Show(L));
        L.Find();
        Observer.Observe('Find', Show(L));
        Observer.Observe('Find =>', Format(L.Find('=>')) + Show(L));
        Observer.Observe('Find >', Format(L.Find('>')) + Show(L));
        L.SetRange(Id, 6);
        Observer.Observe('Find > 6', Format(L.Find('>')) + Show(L));
        Observer.Expect('with lookup filter', '3[,,0]');
        Observer.Expect('stored filter', '3[A-1,,0]');
        Observer.Expect('two lookups', '3[,,0]');
        Observer.Expect('stored first', '3[,,0]');
        Observer.Expect('filter group 2', '3[,,0]');
        Observer.Expect('walk', '4[A1,,0]');
        Observer.Expect('walk, filter', '4[A1,,0]');
        Observer.Expect('walk, filter, Next', '11[AB,,0]');
        Observer.Expect('Next back', '01[AB,,0]');
        Observer.Expect('unfiltered Next', '15[G2,,0]');
        Observer.Expect('Get inside', '5[G2,,0]');
        Observer.Expect('Find', '5[G2,,0]');
        Observer.Expect('Find =>', 'Yes5[G2,,0]');
        Observer.Expect('Find >', 'No5[G2,,0]');
        Observer.Expect('Find > 6', 'Yes6[G2,,0]');
        Observer.Verify();
    end;

    // The same through a RecordRef that has the key from SetView or from GetTable.
    local procedure ShowRef(var Ref: RecordRef): Text
    begin
        exit(Format(Ref.Field(1).Value()) + '[' + Format(Ref.Field(10).Value()) + ',' + Format(Ref.Field(12).Value()) + ',' +
            Format(Ref.Field(13).Value()) + ']');
    end;

    local procedure Open(var Ref: RecordRef; KeyName: Text; FromRecord: Boolean)
    var
        L: Record "REC KLC Line";
    begin
        Clear(Ref);
        if FromRecord then begin
            SetKey(L, KeyName);
            Ref.GetTable(L);
            exit;
        end;
        Ref.Open(Database::"REC KLC Line");
        case KeyName of
            'Code':
                Ref.SetView('SORTING("Group Code")');
            'Text':
                Ref.SetView('SORTING("Group Text")');
            'No':
                Ref.SetView('SORTING("Group No.")');
        end;
    end;

    local procedure FindOne(var Ref: RecordRef; Which: Text; IdFilter: Text)
    begin
        Ref.Field(1).SetFilter(IdFilter);
        case Which of
            'FindFirst':
                Ref.FindFirst();
            'FindLast':
                Ref.FindLast();
            'FindSet':
                Ref.FindSet();
            else
                Ref.Find(Which);
        end;
    end;

    local procedure RefSteps(KeyName: Text; FromRecord: Boolean; Which: Text; IdFilter: Text; KeepFilter: Boolean) Result: Text
    var
        Ref: RecordRef;
        Way: Integer;
    begin
        for Way := 0 to 1 do begin
            Open(Ref, KeyName, FromRecord);
            FindOne(Ref, Which, IdFilter);
            Result += ShowRef(Ref) + ' ';
            if not KeepFilter then
                Ref.Field(1).SetRange();
            Result += Format(Ref.Next(1 - 2 * Way)) + ':' + ShowRef(Ref) + ' ';
        end;
    end;

    local procedure RefWalks(KeyName: Text; FromRecord: Boolean; Range: Text; Pair: Text)
    var
        Observer: Codeunit "Probe Observer";
        Which: Text;
        Removed: Text;
    begin
        Data.Initialize();
        Removed := '3[,,0] 1:7[,,0] 3[,,0] 0:3[,,0] ';
        foreach Which in 'FindFirst,FindLast,FindSet,-,+'.Split(',') do begin
            Observer.Observe(Which + ' free', RefSteps(KeyName, FromRecord, Which, '3', false));
            Observer.Expect(Which + ' free', Removed);
        end;
        foreach Which in 'FindLast,FindSet,-,+'.Split(',') do begin
            Observer.Observe(Which + ' kept', RefSteps(KeyName, FromRecord, Which, '3', true));
            Observer.Expect(Which + ' kept', '3[,,0] 0:3[,,0] 3[,,0] 0:3[,,0] ');
        end;
        Observer.Observe('3|3', RefSteps(KeyName, FromRecord, 'FindFirst', '3|3', false));
        Observer.Observe('3..3', RefSteps(KeyName, FromRecord, 'FindFirst', '3..3', false));
        Observer.Observe('3|4', RefSteps(KeyName, FromRecord, 'FindFirst', '3|4', false));
        Observer.Expect('3|3', Removed);
        Observer.Expect('3..3', Range);
        Observer.Expect('3|4', Pair);
        Observer.Verify();
    end;

    [Test]
    procedure Ref_View_Code()
    begin
        RefWalks('Code', false, '3[A-1,,0] 1:1[AB,,0] 3[A-1,,0] -1:4[A1,,0] ', '4[A1,,0] 1:3[A-1,,0] 4[A1,,0] -1:2[A_1,,0] ');
    end;

    [Test]
    procedure Ref_View_Text()
    begin
        RefWalks('Text', false, '3[,A-1,0] 1:1[,AB,0] 3[,A-1,0] -1:4[,A1,0] ', '4[,A1,0] 1:3[,A-1,0] 4[,A1,0] -1:2[,A_1,0] ');
    end;

    [Test]
    procedure Ref_View_No()
    begin
        RefWalks('No', false, '3[,,2] 1:4[,,5] 3[,,2] -1:2[,,2] ', '3[,,2] 1:4[,,5] 3[,,2] -1:2[,,2] ');
    end;

    [Test]
    procedure Ref_GetTable_Code()
    begin
        RefWalks('Code', true, '3[A-1,,0] 1:1[AB,,0] 3[A-1,,0] -1:4[A1,,0] ', '4[A1,,0] 1:3[A-1,,0] 4[A1,,0] -1:2[A_1,,0] ');
    end;

    [Test]
    procedure Ref_GetTable_Text()
    begin
        RefWalks('Text', true, '3[,A-1,0] 1:1[,AB,0] 3[,A-1,0] -1:4[,A1,0] ', '4[,A1,0] 1:3[,A-1,0] 4[,A1,0] -1:2[,A_1,0] ');
    end;

    [Test]
    procedure Ref_GetTable_No()
    begin
        RefWalks('No', true, '3[,,2] 1:4[,,5] 3[,,2] -1:2[,,2] ', '3[,,2] 1:4[,,5] 3[,,2] -1:2[,,2] ');
    end;

    // The first Next after FindFirst reads the row again and fills its lookups; after the other finds it does not.
    [Test]
    procedure Ref_FindFirst_FilterKept()
    var
        Observer: Codeunit "Probe Observer";
        FromRecord: Boolean;
    begin
        Data.Initialize();
        foreach FromRecord in FalseAndTrue() do begin
            Observer.Observe('Code ' + Format(FromRecord, 0, 2), RefSteps('Code', FromRecord, 'FindFirst', '3', true));
            Observer.Observe('Text ' + Format(FromRecord, 0, 2), RefSteps('Text', FromRecord, 'FindFirst', '3', true));
            Observer.Observe('No ' + Format(FromRecord, 0, 2), RefSteps('No', FromRecord, 'FindFirst', '3', true));
            Observer.Expect('Code ' + Format(FromRecord, 0, 2), '3[,,0] 1:3[A-1,,0] 3[,,0] 0:3[,,0] ');
            Observer.Expect('Text ' + Format(FromRecord, 0, 2), '3[,,0] 1:3[,A-1,0] 3[,,0] 0:3[,,0] ');
            Observer.Expect('No ' + Format(FromRecord, 0, 2), '3[,,0] 1:3[,,2] 3[,,0] 0:3[,,0] ');
        end;
        Observer.Verify();
    end;

    local procedure FalseAndTrue() Both: List of [Boolean]
    begin
        Both.Add(false);
        Both.Add(true);
    end;

    // A second find after the filter is removed: the position holds the blank lookups the first find left.
    local procedure FindsAgain(FromRecord: Boolean; Again: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
        Ref: RecordRef;
        Which: Text;
    begin
        Data.Initialize();
        foreach Which in 'FindFirst,FindLast,FindSet,-,+'.Split(',') do begin
            Open(Ref, 'Code', FromRecord);
            FindOne(Ref, Which, '3');
            Ref.Field(1).SetRange();
            Observer.Observe(Which + ' then ' + Again, Format(Ref.Find(Again), 0, 2) + ' ' + ShowRef(Ref));
            Observer.Expect(Which + ' then ' + Again, Expected);
        end;
        Observer.Verify();
    end;

    [Test]
    procedure Ref_View_FindAgain_Equal()
    begin
        FindsAgain(false, '=', '0 3[,,0]');
    end;

    [Test]
    procedure Ref_View_FindAgain_EqualGreater()
    begin
        FindsAgain(false, '=>', '1 7[,,0]');
    end;

    [Test]
    procedure Ref_View_FindAgain_Greater()
    begin
        FindsAgain(false, '>', '1 7[,,0]');
    end;

    [Test]
    procedure Ref_View_FindAgain_Less()
    begin
        FindsAgain(false, '<', '0 3[,,0]');
    end;

    [Test]
    procedure Ref_GetTable_FindAgain_Equal()
    begin
        FindsAgain(true, '=', '0 3[,,0]');
    end;

    [Test]
    procedure Ref_GetTable_FindAgain_EqualGreater()
    begin
        FindsAgain(true, '=>', '1 7[,,0]');
    end;

    [Test]
    procedure Ref_GetTable_FindAgain_Greater()
    begin
        FindsAgain(true, '>', '1 7[,,0]');
    end;

    [Test]
    procedure Ref_GetTable_FindAgain_Less()
    begin
        FindsAgain(true, '<', '0 3[,,0]');
    end;

    // Find('=') compares the position with the looked up values of now.
    [Test]
    procedure Equal_Rec()
    begin
        Finds(1, 'Code', '=', '1 5 G2 0: 6 9', '1 5 G2 0: 6 9', '1 7  0: 8', '0 1 AB 0: 5 6 9', '0 5 G2 0: 6 9', '0 5 G2 0: 6 9');
    end;

    [Test]
    procedure Equal_Ref_View()
    begin
        Finds(2, 'Code', '=', '0 5  0: 7 8 10 2 4 3 1 5 6 9', '0 5  0: 5 6 9', '', '0 1  0: 5 6 9',
            '0 5  0: 7 8 10 2 4 5 3 1 6 9', '0 5  0: 6 9');
    end;

    [Test]
    procedure Equal_Ref_GetTable()
    begin
        Finds(3, 'Code', '=', '0 5  0: 7 8 10 2 4 3 1 5 6 9', '0 5  0: 5 6 9', '', '0 1  0: 5 6 9',
            '0 5  0: 7 8 10 2 4 5 3 1 6 9', '0 5  0: 6 9');
    end;

    // The looked up value of row 7 is blank itself: after a find of one key the row is not found either.
    [Test]
    procedure Equal_Ref_View_Blank()
    begin
        FindsBlankRow(2, '0 7  0: 8');
    end;

    [Test]
    procedure Equal_Ref_GetTable_Blank()
    begin
        FindsBlankRow(3, '0 7  0: 8');
    end;

    local procedure RecFind(var L: Record "REC KLC Line"; Which: Text): Text
    begin
        if Which = ' ' then
            exit(Format(L.Find(), 0, 2) + ' ' + Format(L.Id) + ' ' + L."Group Code");
        exit(Format(L.Find(Which), 0, 2) + ' ' + Format(L.Id) + ' ' + L."Group Code");
    end;

    // On a Record: after a find of one key, and after a Modify of the field the lookup reads by.
    [Test]
    procedure Equal_Rec_AfterOneKey()
    var
        L: Record "REC KLC Line";
        Observer: Codeunit "Probe Observer";
        Which: Text;
    begin
        Data.Initialize();
        foreach Which in ' ,=,=>'.Split(',') do begin
            Clear(L);
            L.SetCurrentKey("Group Code");
            L.SetRange(Id, 3);
            L.FindFirst();
            L.SetRange(Id);
            Observer.Observe('one key, ' + Which, RecFind(L, Which));
        end;
        Observer.Expect('one key,  ', '0 3 ');
        Observer.Expect('one key, =', '0 3 ');
        Observer.Expect('one key, =>', '1 7 ');
        Observer.Verify();
    end;

    [Test]
    procedure Equal_Rec_AfterModify()
    var
        L: Record "REC KLC Line";
        Observer: Codeunit "Probe Observer";
        Which: Text;
    begin
        foreach Which in ' ,=,=>'.Split(',') do begin
            Data.Initialize();
            Clear(L);
            L.SetCurrentKey("Group Code");
            L.Get(3);
            L."Source Line No." := 0;
            L.Modify();
            Observer.Observe('modified, ' + Which, RecFind(L, Which));
        end;
        Observer.Expect('modified,  ', '0 3 A-1');
        Observer.Expect('modified, =', '0 3 A-1');
        Observer.Expect('modified, =>', '1 1 AB');
        Observer.Verify();
    end;
}

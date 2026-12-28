// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-find-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the objects of KeyLookupFlowFieldComposition.al, test codeunit 71608
// Probe (al-runner 10555): which lookup fields a find fills on a record sorted by a lookup FlowField when its filter leaves
//   one primary key, and where Next goes from there.
// BC versions: measured on a local BC 28.5 only.
codeunit 71608 "REC KLC Single Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC KLC Data";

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
        Ref.Open(Database::"REC KLC Line");
        case KeyName of
            'Code':
                Ref.SetView('SORTING("Group Code")');
            'Text':
                Ref.SetView('SORTING("Group Text")');
            'No':
                Ref.SetView('SORTING("Group No.")');
        end;
        Ref.Field(1).SetFilter(IdFilter);
        if Which = 'FindLast' then
            Ref.FindLast()
        else
            Ref.FindFirst();
        Result += 'ref ' + Format(Ref.Field(1).Value()) + '[' + Format(Ref.Field(10).Value()) + ',' + Format(Ref.Field(12).Value()) +
            ',' + Format(Ref.Field(13).Value()) + ']';
    end;

    local procedure Read(var L: Record "REC KLC Line"; KeyName: Text; Which: Text; IdFilter: Text): Text
    begin
        case KeyName of
            'Code':
                L.SetCurrentKey("Group Code");
            'Text':
                L.SetCurrentKey("Group Text");
            'No':
                L.SetCurrentKey("Group No.");
        end;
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
}

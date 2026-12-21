// Neighbor app of al-runner issue 10842: the cells of corpus PR 2262 DeleteAllMediaSetHoldersTests.al (BC 27.5, 28.5, 29.0 values).
// No test: a table with only a Media field and unknown install rows. The runner knows every table an app creates, so no app here can make rows it does not know. The code also skips a table by its field kinds before it looks at rows, so such rows could not change the answer.
codeunit 50252 "NB DMH Observer"
{
    var
        Wanted: Dictionary of [Text, Text];
        Names: List of [Text];
        Vals: Dictionary of [Text, Text];

    procedure Observe(Name: Text; Value: Text)
    begin
        if not Vals.ContainsKey(Name) then
            Names.Add(Name);
        Vals.Set(Name, Value);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Wanted.Set(Name, Value);
    end;

    procedure Verify()
    var
        N: Text;
        All: Text;
    begin
        foreach N in Names do
            if not Wanted.ContainsKey(N) then
                All += N + ': unexpected [' + Vals.Get(N) + '] '
            else
                if Wanted.Get(N) <> Vals.Get(N).TrimEnd(' ') then
                    All += N + ': want [' + Wanted.Get(N) + '] got [' + Vals.Get(N) + '] ';
        if All <> '' then
            Error(All);
    end;
}


table 50250 "NB DMH Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50253 "NB DMH MediaOnly"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50251 "NB DMH Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NB DMH Observer";
        Items: List of [Guid];
        ItemNames: List of [Text];
        PicIds: List of [Guid];
        FirstItem: Dictionary of [Integer, Guid];

    local procedure PngIn(var TempBlob: Codeunit "Temp Blob"; var Ins: InStream)
    var
        Base64: Codeunit "Base64 Convert";
        Out: OutStream;
    begin
        Clear(TempBlob);
        TempBlob.CreateOutStream(Out);
        Base64.FromBase64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==', Out);
        TempBlob.CreateInStream(Ins);
    end;

    local procedure Kept() Result: Text
    var
        TenantMedia: Record "Tenant Media";
        i: Integer;
        S: Text;
        P: Text;
    begin
        for i := 1 to Items.Count() do
            if TenantMedia.Get(Items.Get(i)) then
                S += ItemNames.Get(i) + ',';
        for i := 1 to PicIds.Count() do
            if TenantMedia.Get(PicIds.Get(i)) then
                P += Format(i) + ',';
        Result := 'S[' + S + '] P[' + P + ']';
    end;

    local procedure LogText(): Text
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        if Cfg.Log() = '' then
            exit('');
        exit(' L[' + Cfg.Log() + ']');
    end;

    local procedure LeftRows(): Text
    var
        R: Record "NB MX Body";
        Rest: Text;
    begin
        if R.FindSet() then
            repeat
                Rest += Format(R.Id) + '=' + Format(R.Pics.Count()) + ' ';
            until R.Next() = 0;
        exit(Rest);
    end;

    local procedure LeftMediaOnly(): Text
    var
        M: Record "NB DMH MediaOnly";
        Rest: Text;
    begin
        if M.FindSet() then
            repeat
                Rest += Format(M.Id) + '=' + Format(not IsNullGuid(M.Pic.MediaId())) + ' ';
            until M.Next() = 0;
        if Rest = '' then
            exit('');
        exit(' M[' + Rest + ']');
    end;

    local procedure LeftOther(): Text
    var
        O: Record "NB DMH Other";
        Rest: Text;
    begin
        if O.FindSet() then
            repeat
                Rest += Format(O.Id) + '=' + Format(O.Pics.Count()) + '/' + Format(not IsNullGuid(O.Pic.MediaId())) + ' ';
            until O.Next() = 0;
        if Rest = '' then
            exit('');
        exit(' O[' + Rest + ']');
    end;

    // A company other than the one the test runs in (created when there is none).
    local procedure OtherCompany(): Text
    var
        C: Record Company;
    begin
        if not C.Get('LT DMH Other Co') then begin
            C.Init();
            C.Name := 'LT DMH Other Co';
            C.Insert();
        end;
        exit(C.Name);
    end;

    local procedure LeftOtherCompany(): Text
    var
        O: Record "NB DMH Other";
        Rest: Text;
    begin
        O.ChangeCompany(OtherCompany());
        if O.FindSet() then
            repeat
                Rest += Format(O.Id) + '=' + Format(O.Pics.Count()) + '/' + Format(not IsNullGuid(O.Pic.MediaId())) + ' ';
            until O.Next() = 0;
        if Rest = '' then
            exit('');
        exit(' C[' + Rest + ']');
    end;

    // Rows 1 to StrLen(Sizes) of the Body table, row n with a Media and a set of Sizes[n] items (0: no set); all with the same Grp when Ties.
    local procedure Seed(Sizes: Text; Ties: Boolean)
    var
        R: Record "NB MX Body";
        O: Record "NB DMH Other";
        M: Record "NB DMH MediaOnly";
        TempBlob: Codeunit "Temp Blob";
        Cfg: Codeunit "NB MX Cfg";
        Ins: InStream;
        n: Integer;
        j: Integer;
        K: Integer;
    begin
        Cfg.SetMode('');
        R.DeleteAll();
        O.DeleteAll();
        M.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
        Clear(FirstItem);
        for n := 1 to StrLen(Sizes) do begin
            R.Init();
            R.Id := n;
            if Ties then
                R.Grp := 7
            else
                R.Grp := 100 - n;
            R.T := 100000T + n * 1000;
            PngIn(TempBlob, Ins);
            R.Pic.ImportStream(Ins, 'pic');
            K := StrPos('0123456789abcdef', LowerCase(CopyStr(Sizes, n, 1))) - 1;
            for j := 1 to K do begin
                PngIn(TempBlob, Ins);
                R.Pics.ImportStream(Ins, 'set');
            end;
            R.Insert();
            PicIds.Add(R.Pic.MediaId());
            for j := 1 to K do begin
                Items.Add(R.Pics.Item(j));
                ItemNames.Add(Format(n) + '.' + Format(j));
            end;
            if K > 0 then
                FirstItem.Add(n, R.Pics.Item(1));
        end;
    end;

    // Extra rows that hold what a row of the seed holds. Each word of Extra is a letter, the row it takes from and the row (or other-table id) it gives to:
    //   c: row B is a copy of row A (the same Media and the same set id); s: row B holds the set id of row A (its own Media); m: row B holds the Media of A;
    //   r: row B (a row of the seed) holds the set id of row A instead of its own; x: the set of row B also (k, u, n: as o, t, p, for a row of the table in another company) takes the first item of row A (a member of another set);
    //   q: the table with only a Media field, id B, holds a new Media; w: that table, id B, holds the Media of A;
    //   o: other table, id B, holds a new set with the first item of row A; t: other table, id B, holds the set id of row A; p: other table, id B, holds the Media of A.
    local procedure Extras(Extra: Text)
    var
        R: Record "NB MX Body";
        S: Record "NB MX Body";
        O: Record "NB DMH Other";
        M: Record "NB DMH MediaOnly";
        TempBlob: Codeunit "Temp Blob";
        Ins: InStream;
        W: Text;
        A: Integer;
        B: Integer;
    begin
        if Extra = '' then
            exit;
        foreach W in Extra.Split(' ') do begin
            Evaluate(A, W.Substring(2, 1));
            Evaluate(B, W.Substring(4, 1));
            case CopyStr(W, 1, 1) of
                'c':
                    begin
                        R.Get(A);
                        S := R;
                        S.Id := B;
                        S.Insert();
                    end;
                's':
                    begin
                        R.Get(A);
                        S.Init();
                        S.Id := B;
                        S.Pics := R.Pics;
                        S.Insert();
                    end;
                'm':
                    begin
                        R.Get(A);
                        S.Init();
                        S.Id := B;
                        S.Pic := R.Pic;
                        S.Insert();
                    end;
                'r':
                    begin
                        R.Get(A);
                        S.Get(B);
                        S.Pics := R.Pics;
                        S.Modify();
                    end;
                'x':
                    begin
                        S.Get(B);
                        S.Pics.Insert(FirstItem.Get(A));
                        S.Modify();
                    end;
                'o':
                    begin
                        O.Init();
                        O.Id := B;
                        O.Pics.Insert(FirstItem.Get(A));
                        O.Insert();
                    end;
                'k':
                    begin
                        O.ChangeCompany(OtherCompany());
                        O.DeleteAll();
                        O.Init();
                        O.Id := B;
                        O.Pics.Insert(FirstItem.Get(A));
                        O.Insert();
                    end;
                'u':
                    begin
                        R.Get(A);
                        O.ChangeCompany(OtherCompany());
                        O.DeleteAll();
                        O.Init();
                        O.Id := B;
                        O.Pics := R.Pics;
                        O.Insert();
                    end;
                'n':
                    begin
                        R.Get(A);
                        O.ChangeCompany(OtherCompany());
                        O.DeleteAll();
                        O.Init();
                        O.Id := B;
                        O.Pic := R.Pic;
                        O.Insert();
                    end;
                't':
                    begin
                        R.Get(A);
                        O.Init();
                        O.Id := B;
                        O.Pics := R.Pics;
                        O.Insert();
                    end;
                'q':
                    begin
                        PngIn(TempBlob, Ins);
                        M.Init();
                        M.Id := B;
                        M.Pic.ImportStream(Ins, 'pic');
                        M.Insert();
                    end;
                'w':
                    begin
                        R.Get(A);
                        M.Init();
                        M.Id := B;
                        M.Pic := R.Pic;
                        M.Insert();
                    end;
                'p':
                    begin
                        R.Get(A);
                        O.Init();
                        O.Id := B;
                        O.Pic := R.Pic;
                        O.Insert();
                    end;
            end;
        end;
    end;

    // Flt: filters, separated by space, each group:text (group 0 or 2) with text a..b (SetRange) or a filter expression (SetFilter). Ord: '' primary key, desc, grp, grpdesc.
    local procedure Run(How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        R: Record "NB MX Body";
        F: Text;
        G: Integer;
        Lo: Integer;
        Hi: Integer;
        P: Integer;
        Expr: Text;
        Words: List of [Text];
    begin
        if Flt <> '' then
            foreach F in Flt.Split(' ') do begin
                if CopyStr(F, 1, 1) = 'm' then
                    G := -1
                else
                    Evaluate(G, CopyStr(F, 1, 1));
                Expr := F.Substring(3);
                R.FilterGroup(G);
                P := StrPos(Expr, '..');
                if (P > 0) and (StrPos(Expr, '|') = 0) then begin
                    Evaluate(Lo, CopyStr(Expr, 1, P - 1));
                    Evaluate(Hi, CopyStr(Expr, P + 2));
                    R.SetRange(Id, Lo, Hi);
                end else
                    R.SetFilter(Id, Expr);
                R.FilterGroup(0);
            end;
        case Ord of
            'desc':
                R.Ascending(false);
            'grp':
                R.SetCurrentKey(Grp);
            'grpdesc':
                begin
                    R.SetCurrentKey(Grp);
                    R.Ascending(false);
                end;
        end;
        Words := Opt.Split(' ');
        if Words.Contains('load') then
            R.SetLoadFields(Id);
        if Words.Contains('loadgrp') then
            R.SetLoadFields(Grp);
        if Words.Contains('loadpics') then
            R.SetLoadFields(Pics);
        if Words.Contains('loadpic') then
            R.SetLoadFields(Pic);
        if Words.Contains('g2') then
            R.FilterGroup(2);
        if Words.Contains('gm') then
            R.FilterGroup(-1);
        if How = 'da' then
            R.DeleteAll()
        else
            R.DeleteAll(true);
    end;

    local procedure Cell(Name: Text; Sizes: Text; Ties: Boolean; Extra: Text; Mode: Text; How: Text; Flt: Text; Ord: Text; Opt: Text)
    var
        Cfg: Codeunit "NB MX Cfg";
    begin
        Seed(Sizes, Ties);
        Extras(Extra);
        Cfg.SetTracked(Items, PicIds);
        Cfg.SetMode(Mode);
        Run(How, Flt, Ord, Opt);
        Observer.Observe(Name, Kept() + ' R[' + LeftRows() + ']' + LeftOther() + LeftMediaOnly() + LogText());
        if StrPos(Extra, 'k') + StrPos(Extra, 'u') + StrPos(Extra, 'n') > 0 then
            Observer.Observe(Name + ' (company)', LeftOtherCompany());
    end;

    // Sizes: the first set and a later set, each size on its own.
    [Test]
    procedure Holders_SetSizes()
    var
        S: Text;
        H: Text;
    begin
        Clear(Observer);
        foreach S in '1,2,3,4,5,9,41,14,91,19,412,141,321'.Split(',') do
            foreach H in 'da,dat'.Split(',') do
                Cell('size ' + S + ' ' + H, S, false, '', '', H, '', '', '');
        Observer.Expect('size 1 da', 'S[] P[] R[]');
        Observer.Expect('size 1 dat', 'S[] P[] R[]');
        Observer.Expect('size 2 da', 'S[] P[] R[]');
        Observer.Expect('size 2 dat', 'S[] P[] R[]');
        Observer.Expect('size 3 da', 'S[] P[] R[]');
        Observer.Expect('size 3 dat', 'S[] P[] R[]');
        Observer.Expect('size 4 da', 'S[] P[] R[]');
        Observer.Expect('size 4 dat', 'S[] P[] R[]');
        Observer.Expect('size 5 da', 'S[] P[] R[]');
        Observer.Expect('size 5 dat', 'S[] P[] R[]');
        Observer.Expect('size 9 da', 'S[] P[] R[]');
        Observer.Expect('size 9 dat', 'S[] P[] R[]');
        Observer.Expect('size 41 da', 'S[2.1,] P[] R[]');
        Observer.Expect('size 41 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('size 14 da', 'S[2.1,2.2,2.3,2.4,] P[] R[]');
        Observer.Expect('size 14 dat', 'S[2.1,2.2,2.3,2.4,] P[] R[]');
        Observer.Expect('size 91 da', 'S[2.1,] P[] R[]');
        Observer.Expect('size 91 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('size 19 da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,] P[] R[]');
        Observer.Expect('size 19 dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,] P[] R[]');
        Observer.Expect('size 412 da', 'S[2.1,3.1,3.2,] P[] R[]');
        Observer.Expect('size 412 dat', 'S[2.1,3.1,3.2,] P[] R[]');
        Observer.Expect('size 141 da', 'S[2.1,2.2,2.3,2.4,3.1,] P[] R[]');
        Observer.Expect('size 141 dat', 'S[2.1,2.2,2.3,2.4,3.1,] P[] R[]');
        Observer.Expect('size 321 da', 'S[2.1,2.2,3.1,] P[] R[]');
        Observer.Expect('size 321 dat', 'S[2.1,2.2,3.1,] P[] R[]');
        Observer.Verify();
    end;

    [Test]
    procedure Holders_SetSizesMore()
    var
        S: Text;
        H: Text;
    begin
        Clear(Observer);
        foreach S in '123,4444,999,11111111'.Split(',') do
            foreach H in 'da,dat'.Split(',') do
                Cell('size ' + S + ' ' + H, S, false, '', '', H, '', '', '');
        Cell('size 41 dat desc', '41', false, '', '', 'dat', '', 'desc', '');
        Cell('size 14 dat desc', '14', false, '', '', 'dat', '', 'desc', '');
        Cell('size 41 dat filter 2..2', '41', false, '', '', 'dat', '0:2..2', '', '');
        Cell('size 14 dat filter 2..2', '14', false, '', '', 'dat', '0:2..2', '', '');
        Cell('size 0414 dat', '0414', false, '', '', 'dat', '', '', '');
        Observer.Expect('size 123 da', 'S[2.1,2.2,3.1,3.2,3.3,] P[] R[]');
        Observer.Expect('size 123 dat', 'S[2.1,2.2,3.1,3.2,3.3,] P[] R[]');
        Observer.Expect('size 4444 da', 'S[2.1,2.2,2.3,2.4,3.1,3.2,3.3,3.4,4.1,4.2,4.3,4.4,] P[] R[]');
        Observer.Expect('size 4444 dat', 'S[2.1,2.2,2.3,2.4,3.1,3.2,3.3,3.4,4.1,4.2,4.3,4.4,] P[] R[]');
        Observer.Expect('size 999 da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,3.1,3.2,3.3,3.4,3.5,3.6,3.7,3.8,3.9,] P[] R[]');
        Observer.Expect('size 999 dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,3.1,3.2,3.3,3.4,3.5,3.6,3.7,3.8,3.9,] P[] R[]');
        Observer.Expect('size 11111111 da', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,] P[] R[]');
        Observer.Expect('size 11111111 dat', 'S[2.1,3.1,4.1,5.1,6.1,7.1,8.1,] P[] R[]');
        Observer.Expect('size 41 dat desc', 'S[1.1,1.2,1.3,1.4,] P[] R[]');
        Observer.Expect('size 14 dat desc', 'S[1.1,] P[] R[]');
        Observer.Expect('size 41 dat filter 2..2', 'S[1.1,1.2,1.3,1.4,] P[1,] R[1=4 ]');
        Observer.Expect('size 14 dat filter 2..2', 'S[1.1,] P[1,] R[1=1 ]');
        Observer.Expect('size 0414 dat', 'S[3.1,4.1,4.2,4.3,4.4,] P[] R[]');
        Observer.Verify();
    end;

    // A row that survives the statement holds what a deleted row holds.
    [Test]
    procedure Holders_SurvivingRow()
    var
        H: Text;
    begin
        Clear(Observer);
        foreach H in 'da,dat'.Split(',') do begin
            Cell('copy of row 1 survives ' + H, '11', false, 'c1>5', '', H, '0:1..2', '', '');
            Cell('set id of row 1 survives ' + H, '11', false, 's1>5', '', H, '0:1..2', '', '');
            Cell('media of row 1 survives ' + H, '11', false, 'm1>5', '', H, '0:1..2', '', '');
            Cell('set id of row 2 survives ' + H, '11', false, 's2>5', '', H, '0:1..2', '', '');
            Cell('copy of row 2 survives ' + H, '11', false, 'c2>5', '', H, '0:1..2', '', '');
            Cell('set id of row 1 survives, set of 2 ' + H, '22', false, 's1>5', '', H, '0:1..2', '', '');
            Cell('set id of row 1 survives, row 1 set of 3, row 2 of 1 ' + H, '31', false, 's1>5', '', H, '0:1..2', '', '');
            Cell('set id of row 3 survives ' + H, '111', false, 's3>5', '', H, '0:1..2', '', '');
            Cell('copy of row 1 survives all rows ' + H, '11', false, 'c1>5', '', H, '', '', '');
            Cell('set of row 2 holds item of row 1, row 3 survives ' + H, '101', false, 'x1>2', '', H, '0:1..2', '', '');
            Cell('set of row 3 holds item of row 1 ' + H, '110', false, 'x1>3', '', H, '0:1..2', '', '');
            Cell('set of row 2 holds item of row 1, set of row 2 survives under row 5 ' + H, '101', false, 'x1>2 s2>5', '', H, '0:1..2', '', '');
            Cell('set of row 2 holds item of row 1, row 5 holds set of row 2, rows 1..3 ' + H, '101', false, 'x1>2 s2>5', '', H, '0:1..3', '', '');
        end;
        Observer.Expect('copy of row 1 survives da', 'S[1.1,] P[1,] R[5=1 ]');
        Observer.Expect('set id of row 1 survives da', 'S[1.1,] P[] R[5=1 ]');
        Observer.Expect('media of row 1 survives da', 'S[2.1,] P[1,] R[5=0 ]');
        Observer.Expect('set id of row 2 survives da', 'S[2.1,] P[] R[5=1 ]');
        Observer.Expect('copy of row 2 survives da', 'S[2.1,] P[2,] R[5=1 ]');
        Observer.Expect('set id of row 1 survives, set of 2 da', 'S[1.1,1.2,] P[] R[5=2 ]');
        Observer.Expect('set id of row 1 survives, row 1 set of 3, row 2 of 1 da', 'S[1.1,1.2,1.3,] P[] R[5=3 ]');
        Observer.Expect('set id of row 3 survives da', 'S[2.1,3.1,] P[3,] R[3=1 5=1 ]');
        Observer.Expect('copy of row 1 survives all rows da', 'S[2.1,] P[] R[]');
        Observer.Expect('set of row 2 holds item of row 1, row 3 survives da', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('set of row 3 holds item of row 1 da', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('set of row 2 holds item of row 1, set of row 2 survives under row 5 da', 'S[1.1,3.1,] P[3,] R[3=1 5=1 ]');
        Observer.Expect('set of row 2 holds item of row 1, row 5 holds set of row 2, rows 1..3 da', 'S[1.1,3.1,] P[] R[5=1 ]');
        Observer.Expect('copy of row 1 survives dat', 'S[1.1,] P[1,] R[5=1 ]');
        Observer.Expect('set id of row 1 survives dat', 'S[1.1,] P[] R[5=1 ]');
        Observer.Expect('media of row 1 survives dat', 'S[2.1,] P[1,] R[5=0 ]');
        Observer.Expect('set id of row 2 survives dat', 'S[2.1,] P[] R[5=1 ]');
        Observer.Expect('copy of row 2 survives dat', 'S[2.1,] P[2,] R[5=1 ]');
        Observer.Expect('set id of row 1 survives, set of 2 dat', 'S[1.1,1.2,] P[] R[5=2 ]');
        Observer.Expect('set id of row 1 survives, row 1 set of 3, row 2 of 1 dat', 'S[1.1,1.2,1.3,] P[] R[5=3 ]');
        Observer.Expect('set id of row 3 survives dat', 'S[2.1,3.1,] P[3,] R[3=1 5=1 ]');
        Observer.Expect('copy of row 1 survives all rows dat', 'S[2.1,] P[] R[]');
        Observer.Expect('set of row 2 holds item of row 1, row 3 survives dat', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('set of row 3 holds item of row 1 dat', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('set of row 2 holds item of row 1, set of row 2 survives under row 5 dat', 'S[1.1,3.1,] P[3,] R[3=1 5=1 ]');
        Observer.Expect('set of row 2 holds item of row 1, row 5 holds set of row 2, rows 1..3 dat', 'S[1.1,3.1,] P[] R[5=1 ]');
        Observer.Verify();
    end;

    // A row of another table holds what a deleted row holds.
    [Test]
    procedure Holders_OtherTable()
    var
        H: Text;
    begin
        Clear(Observer);
        foreach H in 'da,dat'.Split(',') do begin
            Cell('other set holds item of row 1 ' + H, '11', false, 'o1>1', '', H, '0:1..2', '', '');
            Cell('other set holds item of row 2 ' + H, '11', false, 'o2>1', '', H, '0:1..2', '', '');
            Cell('other table holds set id of row 1 ' + H, '11', false, 't1>1', '', H, '0:1..2', '', '');
            Cell('other table holds set id of row 2 ' + H, '11', false, 't2>1', '', H, '0:1..2', '', '');
            Cell('other table holds media of row 1 ' + H, '11', false, 'p1>1', '', H, '0:1..2', '', '');
            Cell('other table holds media of row 2 ' + H, '11', false, 'p2>1', '', H, '0:1..2', '', '');
            Cell('other set holds item of row 1, set sizes 3 ' + H, '31', false, 'o1>1', '', H, '0:1..2', '', '');
        end;
        Observer.Expect('other set holds item of row 1 da', 'S[1.1,2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other set holds item of row 2 da', 'S[2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other table holds set id of row 1 da', 'S[2.1,] P[] R[] O[1=0/No ]');
        Observer.Expect('other table holds set id of row 2 da', 'S[2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other table holds media of row 1 da', 'S[2.1,] P[] R[] O[1=0/Yes ]');
        Observer.Expect('other table holds media of row 2 da', 'S[2.1,] P[] R[] O[1=0/Yes ]');
        Observer.Expect('other set holds item of row 1, set sizes 3 da', 'S[1.1,2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other set holds item of row 1 dat', 'S[1.1,2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other set holds item of row 2 dat', 'S[2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other table holds set id of row 1 dat', 'S[2.1,] P[] R[] O[1=0/No ]');
        Observer.Expect('other table holds set id of row 2 dat', 'S[2.1,] P[] R[] O[1=1/No ]');
        Observer.Expect('other table holds media of row 1 dat', 'S[2.1,] P[] R[] O[1=0/Yes ]');
        Observer.Expect('other table holds media of row 2 dat', 'S[2.1,] P[] R[] O[1=0/Yes ]');
        Observer.Expect('other set holds item of row 1, set sizes 3 dat', 'S[1.1,2.1,] P[] R[] O[1=1/No ]');
        Observer.Verify();
    end;

    // A row of the table in another company holds what a deleted row holds.
    [Test]
    procedure Holders_OtherCompany()
    var
        H: Text;
    begin
        Clear(Observer);
        foreach H in 'da,dat'.Split(',') do begin
            Cell('company set holds item of row 1 ' + H, '11', false, 'k1>1', '', H, '0:1..2', '', '');
            Cell('company holds set id of row 1 ' + H, '11', false, 'u1>1', '', H, '0:1..2', '', '');
            Cell('company holds media of row 1 ' + H, '11', false, 'n1>1', '', H, '0:1..2', '', '');
        end;
        Observer.Expect('company set holds item of row 1 da', 'S[2.1,] P[] R[]');
        Observer.Expect('company set holds item of row 1 da (company)', ' C[1=1/No ]');
        Observer.Expect('company holds set id of row 1 da', 'S[2.1,] P[] R[]');
        Observer.Expect('company holds set id of row 1 da (company)', ' C[1=0/No ]');
        Observer.Expect('company holds media of row 1 da', 'S[2.1,] P[] R[]');
        Observer.Expect('company holds media of row 1 da (company)', ' C[1=0/Yes ]');
        Observer.Expect('company set holds item of row 1 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('company set holds item of row 1 dat (company)', ' C[1=1/No ]');
        Observer.Expect('company holds set id of row 1 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('company holds set id of row 1 dat (company)', ' C[1=0/No ]');
        Observer.Expect('company holds media of row 1 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('company holds media of row 1 dat (company)', ' C[1=0/Yes ]');
        Observer.Verify();
    end;

    local procedure Combo(Name: Text; F: Text; Mode: Text)
    var
        O: Text;
    begin
        foreach O in ',desc,grp,grpdesc'.Split(',') do
            Cell(Name + ' ' + Mode + ' dat f:' + F + ' o:' + O, '1111', true, '', Mode, 'dat', F, O, '');
    end;

    // Filter expression and group, order (ties in Grp) and OnDelete body (SetRange to the row, empty), each with the others (rows 1 to 4, a set of one item each).
    [Test]
    procedure Combinations_NoFilter_SetRange()
    begin
        Clear(Observer);
        Combo('c1', '', 'sr');
        Combo('c1', '', '');
        Observer.Expect('c1 sr dat f: o:', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c1 sr dat f: o:desc', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('c1 sr dat f: o:grp', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c1 sr dat f: o:grpdesc', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('c1  dat f: o:', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('c1  dat f: o:desc', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Expect('c1  dat f: o:grp', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('c1  dat f: o:grpdesc', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_Range()
    begin
        Clear(Observer);
        Combo('c2', '0:2..3', 'sr');
        Combo('c2', '0:2..3', '');
        Observer.Expect('c2 sr dat f:0:2..3 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c2 sr dat f:0:2..3 o:desc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c2 sr dat f:0:2..3 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c2 sr dat f:0:2..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c2  dat f:0:2..3 o:', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c2  dat f:0:2..3 o:desc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c2  dat f:0:2..3 o:grp', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c2  dat f:0:2..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_Or()
    begin
        Clear(Observer);
        Combo('c3', '0:1|3', 'sr');
        Combo('c3', '0:1|3', '');
        Observer.Expect('c3 sr dat f:0:1|3 o:', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c3 sr dat f:0:1|3 o:desc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c3 sr dat f:0:1|3 o:grp', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c3 sr dat f:0:1|3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c3  dat f:0:1|3 o:', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('c3  dat f:0:1|3 o:desc', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('c3  dat f:0:1|3 o:grp', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('c3  dat f:0:1|3 o:grpdesc', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_GroupOnly()
    begin
        Clear(Observer);
        Combo('c4', '2:2..3', 'sr');
        Combo('c4', '2:2..3', '');
        Observer.Expect('c4 sr dat f:2:2..3 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c4 sr dat f:2:2..3 o:desc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c4 sr dat f:2:2..3 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c4 sr dat f:2:2..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c4  dat f:2:2..3 o:', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c4  dat f:2:2..3 o:desc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c4  dat f:2:2..3 o:grp', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c4  dat f:2:2..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_BothGroups()
    begin
        Clear(Observer);
        Combo('c5', '0:2..4 2:1..3', 'sr');
        Combo('c5', '0:2..4 2:1..3', '');
        Observer.Expect('c5 sr dat f:0:2..4 2:1..3 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c5 sr dat f:0:2..4 2:1..3 o:desc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c5 sr dat f:0:2..4 2:1..3 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c5 sr dat f:0:2..4 2:1..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c5  dat f:0:2..4 2:1..3 o:', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c5  dat f:0:2..4 2:1..3 o:desc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c5  dat f:0:2..4 2:1..3 o:grp', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c5  dat f:0:2..4 2:1..3 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_NotEqual()
    begin
        Clear(Observer);
        Combo('c6', '0:<>2', 'sr');
        Combo('c6', '0:<>2', '');
        Observer.Expect('c6 sr dat f:0:<>2 o:', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c6 sr dat f:0:<>2 o:desc', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('c6 sr dat f:0:<>2 o:grp', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('c6 sr dat f:0:<>2 o:grpdesc', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('c6  dat f:0:<>2 o:', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('c6  dat f:0:<>2 o:desc', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Expect('c6  dat f:0:<>2 o:grp', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('c6  dat f:0:<>2 o:grpdesc', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_DisjointGroups7()
    begin
        Clear(Observer);
        Combo('c7', '0:2..3 2:1..2', 'sr');
        Combo('c7', '0:2..3 2:1..2', '');
        Observer.Expect('c7 sr dat f:0:2..3 2:1..2 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7 sr dat f:0:2..3 2:1..2 o:desc', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7 sr dat f:0:2..3 2:1..2 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7 sr dat f:0:2..3 2:1..2 o:grpdesc', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7  dat f:0:2..3 2:1..2 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7  dat f:0:2..3 2:1..2 o:desc', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7  dat f:0:2..3 2:1..2 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c7  dat f:0:2..3 2:1..2 o:grpdesc', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_DisjointGroups8()
    begin
        Clear(Observer);
        Combo('c8', '2:2..3 0:1..4', 'sr');
        Combo('c8', '2:2..3 0:1..4', '');
        Observer.Expect('c8 sr dat f:2:2..3 0:1..4 o:', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c8 sr dat f:2:2..3 0:1..4 o:desc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c8 sr dat f:2:2..3 0:1..4 o:grp', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('c8 sr dat f:2:2..3 0:1..4 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('c8  dat f:2:2..3 0:1..4 o:', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c8  dat f:2:2..3 0:1..4 o:desc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c8  dat f:2:2..3 0:1..4 o:grp', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('c8  dat f:2:2..3 0:1..4 o:grpdesc', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Combinations_DisjointGroups9()
    begin
        Clear(Observer);
        Combo('c9', '0:1..2 2:3..4', 'sr');
        Combo('c9', '0:1..2 2:3..4', '');
        Observer.Expect('c9 sr dat f:0:1..2 2:3..4 o:', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9 sr dat f:0:1..2 2:3..4 o:desc', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9 sr dat f:0:1..2 2:3..4 o:grp', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9 sr dat f:0:1..2 2:3..4 o:grpdesc', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9  dat f:0:1..2 2:3..4 o:', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9  dat f:0:1..2 2:3..4 o:desc', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9  dat f:0:1..2 2:3..4 o:grp', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Expect('c9  dat f:0:1..2 2:3..4 o:grpdesc', 'S[1.1,2.1,3.1,4.1,] P[1,2,3,4,] R[1=1 2=1 3=1 4=1 ]');
        Observer.Verify();
    end;

    local procedure Load(Mode: Text; F: Text)
    var
        O: Text;
    begin
        foreach O in ',desc,grp,grpdesc'.Split(',') do begin
            Cell('m:' + Mode + ' f:' + F + ' o:' + O + ' load dat', '1111', true, '', Mode, 'dat', F, O, 'load');
            Cell('m:' + Mode + ' f:' + F + ' o:' + O + ' no load dat', '1111', true, '', Mode, 'dat', F, O, '');
        end;
    end;

    // The load list and the OnDelete body (empty, SetRange to the row, read of Tenant Media, both), each with a filter and each order.
    [Test]
    procedure Load_Empty_NoFilter()
    begin
        Clear(Observer);
        Load('', '');
        Observer.Expect('m: f: o: load dat', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('m: f: o: no load dat', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('m: f: o:desc load dat', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Expect('m: f: o:desc no load dat', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Expect('m: f: o:grp load dat', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('m: f: o:grp no load dat', 'S[2.1,3.1,4.1,] P[] R[]');
        Observer.Expect('m: f: o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Expect('m: f: o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[] R[]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Empty_Range()
    begin
        Clear(Observer);
        Load('', '0:2..3');
        Observer.Expect('m: f:0:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:0:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Empty_GroupRange()
    begin
        Clear(Observer);
        Load('', '2:2..3');
        Observer.Expect('m: f:2:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('m: f:2:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Empty_NotEqual()
    begin
        Clear(Observer);
        Load('', '0:<>2');
        Observer.Expect('m: f:0:<>2 o: load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o: no load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:desc load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:desc no load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Expect('m: f:0:<>2 o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Empty_Or()
    begin
        Clear(Observer);
        Load('', '0:1|3');
        Observer.Expect('m: f:0:1|3 o: load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o: no load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:desc load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Expect('m: f:0:1|3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRange_NoFilter()
    begin
        Clear(Observer);
        Load('sr', '');
        Observer.Expect('m:sr f: o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f: o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f: o:desc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f: o:desc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f: o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f: o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f: o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f: o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRange_Range()
    begin
        Clear(Observer);
        Load('sr', '0:2..3');
        Observer.Expect('m:sr f:0:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRange_GroupRange()
    begin
        Clear(Observer);
        Load('sr', '2:2..3');
        Observer.Expect('m:sr f:2:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:2:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRange_NotEqual()
    begin
        Clear(Observer);
        Load('sr', '0:<>2');
        Observer.Expect('m:sr f:0:<>2 o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:<>2 o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:desc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:desc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Expect('m:sr f:0:<>2 o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRange_Or()
    begin
        Clear(Observer);
        Load('sr', '0:1|3');
        Observer.Expect('m:sr f:0:1|3 o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Expect('m:sr f:0:1|3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Observed_NoFilter()
    begin
        Clear(Observer);
        Load('obs', '');
        Observer.Expect('m:obs f: o: load dat', 'S[2.1,3.1,4.1,] P[] R[] L[1:4/4 2:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f: o: no load dat', 'S[2.1,3.1,4.1,] P[] R[] L[1:4/4 2:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f: o:desc load dat', 'S[1.1,2.1,3.1,] P[] R[] L[4:4/4 3:4/4 2:4/4 1:4/4 ]');
        Observer.Expect('m:obs f: o:desc no load dat', 'S[1.1,2.1,3.1,] P[] R[] L[4:4/4 3:4/4 2:4/4 1:4/4 ]');
        Observer.Expect('m:obs f: o:grp load dat', 'S[2.1,3.1,4.1,] P[] R[] L[1:4/4 2:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f: o:grp no load dat', 'S[2.1,3.1,4.1,] P[] R[] L[1:4/4 2:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f: o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[] R[] L[4:4/4 3:4/4 2:4/4 1:4/4 ]');
        Observer.Expect('m:obs f: o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[] R[] L[4:4/4 3:4/4 2:4/4 1:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Observed_Range()
    begin
        Clear(Observer);
        Load('obs', '0:2..3');
        Observer.Expect('m:obs f:0:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:0:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Observed_GroupRange()
    begin
        Clear(Observer);
        Load('obs', '2:2..3');
        Observer.Expect('m:obs f:2:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ] L[2:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Expect('m:obs f:2:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,4,] R[1=1 4=1 ] L[3:4/4 2:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Observed_NotEqual()
    begin
        Clear(Observer);
        Load('obs', '0:<>2');
        Observer.Expect('m:obs f:0:<>2 o: load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ] L[1:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o: no load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ] L[1:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:desc load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ] L[4:4/4 3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:desc no load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ] L[4:4/4 3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ] L[1:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,] R[2=1 ] L[1:4/4 3:4/4 4:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ] L[4:4/4 3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:<>2 o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[2,] R[2=1 ] L[4:4/4 3:4/4 1:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_Observed_Or()
    begin
        Clear(Observer);
        Load('obs', '0:1|3');
        Observer.Expect('m:obs f:0:1|3 o: load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ] L[1:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o: no load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ] L[1:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:desc load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ] L[3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ] L[3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ] L[1:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,4,] R[2=1 4=1 ] L[1:4/4 3:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ] L[3:4/4 1:4/4 ]');
        Observer.Expect('m:obs f:0:1|3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[2,4,] R[2=1 4=1 ] L[3:4/4 1:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRangeObserved_NoFilter()
    begin
        Clear(Observer);
        Load('srobs', '');
        Observer.Expect('m:srobs f: o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f: o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f: o:desc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f: o:desc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f: o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f: o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f: o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f: o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRangeObserved_Range()
    begin
        Clear(Observer);
        Load('srobs', '0:2..3');
        Observer.Expect('m:srobs f:0:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRangeObserved_GroupRange()
    begin
        Clear(Observer);
        Load('srobs', '2:2..3');
        Observer.Expect('m:srobs f:2:2..3 o: load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o: no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:grp load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:grp no load dat', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ] L[2:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:2:2..3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRangeObserved_NotEqual()
    begin
        Clear(Observer);
        Load('srobs', '0:<>2');
        Observer.Expect('m:srobs f:0:<>2 o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:desc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:desc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:grpdesc load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Expect('m:srobs f:0:<>2 o:grpdesc no load dat', 'S[1.1,2.1,3.1,] P[1,2,3,] R[1=1 2=1 3=1 ] L[4:4/4 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Load_SetRangeObserved_Or()
    begin
        Clear(Observer);
        Load('srobs', '0:1|3');
        Observer.Expect('m:srobs f:0:1|3 o: load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o: no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:desc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:desc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:grp load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:grp no load dat', 'S[2.1,3.1,4.1,] P[2,3,4,] R[2=1 3=1 4=1 ] L[1:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:grpdesc load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Expect('m:srobs f:0:1|3 o:grpdesc no load dat', 'S[1.1,2.1,4.1,] P[1,2,4,] R[1=1 2=1 4=1 ] L[3:4/4 ]');
        Observer.Verify();
    end;

    local procedure Shared(Mode: Text)
    var
        H: Text;
        L: Text;
    begin
        foreach H in 'da,dat'.Split(',') do
            foreach L in ',load'.Split(',') do begin
                Cell('m:' + Mode + ' ' + H + ' ' + L + ' independent', '111', false, '', Mode, H, '', '', L);
                Cell('m:' + Mode + ' ' + H + ' ' + L + ' item of row 1 in set of row 2', '101', false, 'x1>2', Mode, H, '', '', L);
                Cell('m:' + Mode + ' ' + H + ' ' + L + ' item of row 1 in set of row 2, filter 1..2', '101', false, 'x1>2', Mode, H, '0:1..2', '', L);
                Cell('m:' + Mode + ' ' + H + ' ' + L + ' item of row 1 in set of row 3, filter 1..2', '110', false, 'x1>3', Mode, H, '0:1..2', '', L);
            end;
    end;

    // Independent and shared items under each body and with and without a load list.
    [Test]
    procedure Shared_Empty()
    begin
        Clear(Observer);
        Shared('');
        Observer.Expect('m: da  independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m: da  item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m: da  item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: da  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: da load independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m: da load item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m: da load item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: da load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: dat  independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m: dat  item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m: dat  item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: dat  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: dat load independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m: dat load item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m: dat load item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m: dat load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Shared_SetRange()
    begin
        Clear(Observer);
        Shared('sr');
        Observer.Expect('m:sr da  independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m:sr da  item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m:sr da  item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:sr da  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:sr da load independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m:sr da load item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m:sr da load item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:sr da load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:sr dat  independent', 'S[2.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat  item of row 1 in set of row 2', 'S[1.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat  item of row 1 in set of row 2, filter 1..2', 'S[1.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat load independent', 'S[2.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat load item of row 1 in set of row 2', 'S[1.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat load item of row 1 in set of row 2, filter 1..2', 'S[1.1,3.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Expect('m:sr dat load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[2,3,] R[2=1 3=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure Shared_Observed()
    begin
        Clear(Observer);
        Shared('obs');
        Observer.Expect('m:obs da  independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m:obs da  item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m:obs da  item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:obs da  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:obs da load independent', 'S[2.1,3.1,] P[] R[]');
        Observer.Expect('m:obs da load item of row 1 in set of row 2', 'S[3.1,] P[] R[]');
        Observer.Expect('m:obs da load item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:obs da load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('m:obs dat  independent', 'S[2.1,3.1,] P[] R[] L[1:3/3 2:3/3 3:3/3 ]');
        Observer.Expect('m:obs dat  item of row 1 in set of row 2', 'S[3.1,] P[] R[] L[1:2/3 2:2/3 3:2/3 ]');
        Observer.Expect('m:obs dat  item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ] L[1:2/3 2:2/3 ]');
        Observer.Expect('m:obs dat  item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ] L[1:2/3 2:2/3 ]');
        Observer.Expect('m:obs dat load independent', 'S[2.1,3.1,] P[] R[] L[1:3/3 2:3/3 3:3/3 ]');
        Observer.Expect('m:obs dat load item of row 1 in set of row 2', 'S[3.1,] P[] R[] L[1:2/3 2:2/3 3:2/3 ]');
        Observer.Expect('m:obs dat load item of row 1 in set of row 2, filter 1..2', 'S[3.1,] P[3,] R[3=1 ] L[1:2/3 2:2/3 ]');
        Observer.Expect('m:obs dat load item of row 1 in set of row 3, filter 1..2', 'S[1.1,2.1,] P[3,] R[3=1 ] L[1:2/3 2:2/3 ]');
        Observer.Verify();
    end;

    // The view of the statement: the filter group the filter is stored in (-1, 0, 2; a filter in group 1 makes the next cell's seed Insert fail on BC 28.5 after a DeleteAll(true), so no cell measures it), the group active when DeleteAll runs (g2, gm), the load list (the primary key,
    // a field, the set, the Media), each with the empty and the SetRange to the row OnDelete (rows 1 to 4, ties in Grp, a set of one item each).
    local procedure View(F: Text)
    var
        Mode: Text;
        Opt: Text;
    begin
        foreach Mode in ',sr'.Split(',') do
            foreach Opt in ',load,g2,gm,loadgrp,loadpics,loadpic'.Split(',') do
                Cell('v' + Mode + ' ' + Opt + ' f:' + F, '1111', true, '', Mode, 'dat', F, '', Opt);
        Cell('v da f:' + F, '1111', true, '', '', 'da', F, '', '');
        Cell('v sr da f:' + F, '1111', true, '', 'sr', 'da', F, '', '');
    end;

    [Test]
    procedure View_m()
    begin
        Clear(Observer);
        View('m:2..3');
        Observer.Expect('v  f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v load f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v g2 f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v gm f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadgrp f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpics f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpic f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('vsr  f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr load f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr g2 f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr gm f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadgrp f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpics f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpic f:m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v da f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v sr da f:m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure View_0m()
    begin
        Clear(Observer);
        View('0:1..4 m:2..3');
        Observer.Expect('v  f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v load f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v g2 f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v gm f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadgrp f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpics f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpic f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('vsr  f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr load f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr g2 f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr gm f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadgrp f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpics f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpic f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v da f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v sr da f:0:1..4 m:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure View_0G2()
    begin
        Clear(Observer);
        View('0:1..4 2:2..3');
        Observer.Expect('v  f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v load f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v g2 f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v gm f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadgrp f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpics f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpic f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('vsr  f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr load f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr g2 f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr gm f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadgrp f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpics f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpic f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v da f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v sr da f:0:1..4 2:2..3', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure View_mG2()
    begin
        Clear(Observer);
        View('m:2..3 2:2..4');
        Observer.Expect('v  f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v load f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v g2 f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v gm f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadgrp f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpics f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v loadpic f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('vsr  f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr load f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr g2 f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr gm f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadgrp f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpics f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpic f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v da f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Expect('v sr da f:m:2..3 2:2..4', 'S[1.1,3.1,4.1,] P[1,4,] R[1=1 4=1 ]');
        Observer.Verify();
    end;

    [Test]
    procedure View_m0()
    begin
        Clear(Observer);
        View('m:1..2 0:2..3');
        Observer.Expect('v  f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v load f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v g2 f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v gm f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v loadgrp f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v loadpics f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v loadpic f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr  f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr load f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr g2 f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr gm f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadgrp f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpics f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('vsr loadpic f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v da f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Expect('v sr da f:m:1..2 0:2..3', 'S[1.1,3.1,4.1,] P[1,3,4,] R[1=1 3=1 4=1 ]');
        Observer.Verify();
    end;

    // Set sizes above nine (a is 10, f is 15): the first set, a later set, and a large set that shares its first item with the set of a surviving row.
    [Test]
    procedure Holders_SetSizesLarge()
    var
        S: Text;
        H: Text;
    begin
        Clear(Observer);
        foreach S in 'a,a1,1a,a2,2a,f1,1f'.Split(',') do
            foreach H in 'da,dat'.Split(',') do
                Cell('size ' + S + ' ' + H, S, false, '', '', H, '', '', '');
        Observer.Expect('size a da', 'S[] P[] R[]');
        Observer.Expect('size a dat', 'S[] P[] R[]');
        Observer.Expect('size a1 da', 'S[2.1,] P[] R[]');
        Observer.Expect('size a1 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('size 1a da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[] R[]');
        Observer.Expect('size 1a dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[] R[]');
        Observer.Expect('size a2 da', 'S[2.1,2.2,] P[] R[]');
        Observer.Expect('size a2 dat', 'S[2.1,2.2,] P[] R[]');
        Observer.Expect('size 2a da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[] R[]');
        Observer.Expect('size 2a dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[] R[]');
        Observer.Expect('size f1 da', 'S[2.1,] P[] R[]');
        Observer.Expect('size f1 dat', 'S[2.1,] P[] R[]');
        Observer.Expect('size 1f da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,2.11,2.12,2.13,2.14,2.15,] P[] R[]');
        Observer.Expect('size 1f dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,2.11,2.12,2.13,2.14,2.15,] P[] R[]');
        Observer.Verify();
    end;

    [Test]
    procedure Holders_SetSizesLargeShared()
    var
        H: Text;
    begin
        Clear(Observer);
        foreach H in 'da,dat'.Split(',') do begin
            Cell('a10 item of row 1 in row 3 ' + H, 'a10', false, 'x1>3', '', H, '0:1..2', '', '');
            Cell('f10 item of row 1 in row 3 ' + H, 'f10', false, 'x1>3', '', H, '0:1..2', '', '');
            Cell('1a0 item of row 2 in row 3 ' + H, '1a0', false, 'x2>3', '', H, '0:1..2', '', '');
            Cell('0a0 item of row 2 in row 3 ' + H, '0a0', false, 'x2>3', '', H, '0:1..2', '', '');
        end;
        Observer.Expect('a10 item of row 1 in row 3 da', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('f10 item of row 1 in row 3 da', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('1a0 item of row 2 in row 3 da', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[3,] R[3=1 ]');
        Observer.Expect('0a0 item of row 2 in row 3 da', 'S[2.1,] P[3,] R[3=1 ]');
        Observer.Expect('a10 item of row 1 in row 3 dat', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('f10 item of row 1 in row 3 dat', 'S[1.1,2.1,] P[3,] R[3=1 ]');
        Observer.Expect('1a0 item of row 2 in row 3 dat', 'S[2.1,2.2,2.3,2.4,2.5,2.6,2.7,2.8,2.9,2.10,] P[3,] R[3=1 ]');
        Observer.Expect('0a0 item of row 2 in row 3 dat', 'S[2.1,] P[3,] R[3=1 ]');
        Observer.Verify();
    end;

    // A table that cannot hold a MediaSet (only a Media field), and two sets of a table outside the statement that list the same item.
    [Test]
    procedure Holders_UnrelatedTables()
    var
        H: Text;
    begin
        Clear(Observer);
        foreach H in 'da,dat'.Split(',') do begin
            Cell('control ' + H, '111', false, '', '', H, '0:1..2', '', '');
            Cell('media-only table, new media ' + H, '111', false, 'q1>1', '', H, '0:1..2', '', '');
            Cell('media-only table, media of row 1 ' + H, '111', false, 'w1>1', '', H, '0:1..2', '', '');
            Cell('media-only table, media of row 3 ' + H, '111', false, 'w3>1', '', H, '0:1..2', '', '');
            Cell('duplicate pair of unrelated sets ' + H, '111', false, 'o3>1 o3>2', '', H, '0:1..2', '', '');
            Cell('duplicate pair and media-only table ' + H, '111', false, 'o3>1 o3>2 q1>1', '', H, '0:1..2', '', '');
            Cell('duplicate pair with row 1 item ' + H, '111', false, 'o1>1 o1>2', '', H, '0:1..2', '', '');
            Cell('item of row 1 in a set of another table ' + H, '111', false, 'o1>1', '', H, '0:1..2', '', '');
        end;
        Observer.Expect('control da', 'S[2.1,3.1,] P[3,] R[3=1 ]');
        Observer.Expect('media-only table, new media da', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('media-only table, media of row 1 da', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('media-only table, media of row 3 da', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('duplicate pair of unrelated sets da', 'S[2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ]');
        Observer.Expect('duplicate pair and media-only table da', 'S[2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ] M[1=Yes ]');
        Observer.Expect('duplicate pair with row 1 item da', 'S[1.1,2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ]');
        Observer.Expect('item of row 1 in a set of another table da', 'S[1.1,2.1,3.1,] P[3,] R[3=1 ] O[1=1/No ]');
        Observer.Expect('control dat', 'S[2.1,3.1,] P[3,] R[3=1 ]');
        Observer.Expect('media-only table, new media dat', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('media-only table, media of row 1 dat', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('media-only table, media of row 3 dat', 'S[2.1,3.1,] P[3,] R[3=1 ] M[1=Yes ]');
        Observer.Expect('duplicate pair of unrelated sets dat', 'S[2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ]');
        Observer.Expect('duplicate pair and media-only table dat', 'S[2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ] M[1=Yes ]');
        Observer.Expect('duplicate pair with row 1 item dat', 'S[1.1,2.1,3.1,] P[3,] R[3=1 ] O[1=1/No 2=1/No ]');
        Observer.Expect('item of row 1 in a set of another table dat', 'S[1.1,2.1,3.1,] P[3,] R[3=1 ] O[1=1/No ]');
        Observer.Verify();
    end;
}

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/navapp/navapp-listresources-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); the resources in session/res (nrs, sub, lrb), added here: session/res/lrb (four files)
// local object: ids 79190 and 79191 and the prefix "PB Resource" are free in the whole tree (check-object-ids).
// Probe (al-runner PR 10804, follow-up of NavAppResourceListJson.al): which names NavApp.ListResources(Filter) returns for filter forms
//   that file does not pin: a name without a folder for a file one, two and three folders down, a name with folders from the
//   middle of the path, names with blanks, backslashes and a leading slash, and wildcards before and after a folder. The list is read
//   sorted (the order is not stable), as 'count=N [name]...'. Every cell is the same on BC 27.5, 28.5 and 29.0.
//   Facts: a filter without a wildcard matches a resource whose name ends in the filter at a folder boundary: d.yaml finds nrs/sub/d.yaml,
//   f.yaml finds nrs/sub/deep/f.yaml (three folders down), sub/d.yaml, deep/f.yaml and sub/deep/f.yaml find them, nested.txt finds
//   sub/nested.txt, a file in the root is found by its name, and a name that exists in three folders (dup.lrb) finds all three, while
//   m/dup.lrb finds the one below m. nrs/greeting.txt finds nothing (the file is in the root). A leading slash is accepted (/a.yaml finds
//   nrs/a.yaml; /nrs/a.yaml finds nothing). A blank before or after the filter, a tab, a CR LF, a filter of one blank, a backslash anywhere
//   (also nrs\a.yaml), ./, // and .. in the path, and a trailing slash find nothing, with no error. The filter is case sensitive.
//   Wildcard forms are not the glob forms of NavAppResourceListJson.al alone: *d.yaml and */d.yaml and */sub/d.yaml find nrs/sub/d.yaml AND
//   nrs/sub/deep/f.yaml; *b.yaml finds nrs/b.yaml, nrs/sub/d.yaml and nrs/sub/deep/f.yaml; *p.lrb finds all three dup.lrb. The cells record
//   what BC returned; the rule that gives these lists is not claimed here.
//   Measured with a standalone app on local BC 27.5, 28.5 and 29.0 (Linux, W1, en-US session) on 2026-12-14.
// BC versions: 27, 28, 29 by CI
codeunit 79190 "PB Resource Probe"
{
    procedure Tab(): Text
    var
        T: Text[1];
    begin
        T[1] := 9;
        exit(T);
    end;

    procedure Cr(): Text
    var
        T: Text[1];
    begin
        T[1] := 13;
        exit(T);
    end;

    procedure Lf(): Text
    var
        T: Text[1];
    begin
        T[1] := 10;
        exit(T);
    end;

    procedure Cell(var Observer: Codeunit "Probe Observer"; Label: Text; Filter: Text)
    begin
        ClearLastError();
        Observer.Observe('<' + Label + '>', Result(Filter));
    end;

    [TryFunction]
    local procedure TryList(Filter: Text; var Names: List of [Text])
    begin
        Names := NavApp.ListResources(Filter);
    end;

    local procedure Before(Sorted: List of [Text]; I: Integer; Name: Text): Boolean
    begin
        if I > Sorted.Count() then
            exit(false);
        exit(Sorted.Get(I) < Name);
    end;

    local procedure Result(Filter: Text): Text
    var
        Names: List of [Text];
        Sorted: List of [Text];
        Name: Text;
        I: Integer;
        R: Text;
    begin
        if not TryList(Filter, Names) then begin
            R := 'E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode();
            ClearLastError();
            exit(R);
        end;
        foreach Name in Names do begin
            I := 1;
            while Before(Sorted, I, Name) do
                I += 1;
            if I > Sorted.Count() then
                Sorted.Add(Name)
            else
                Sorted.Insert(I, Name);
        end;
        R := 'count=' + Format(Names.Count());
        foreach Name in Sorted do
            R += ' [' + Name + ']';
        exit(R);
    end;
}

codeunit 79191 "PB Resource Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Filter_BareDeep()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Resource Probe";
    begin
        Probe.Cell(Observer, 'list(d.yaml)', 'd.yaml');
        Probe.Cell(Observer, 'list(e.xml)', 'e.xml');
        Probe.Cell(Observer, 'list(f.yaml)', 'f.yaml');
        Probe.Cell(Observer, 'list(sub/d.yaml)', 'sub/d.yaml');
        Probe.Cell(Observer, 'list(deep/f.yaml)', 'deep/f.yaml');
        Probe.Cell(Observer, 'list(sub/deep/f.yaml)', 'sub/deep/f.yaml');
        Probe.Cell(Observer, 'list(nrs/sub/d.yaml)', 'nrs/sub/d.yaml');
        Probe.Cell(Observer, 'list(nrs/sub/deep/f.yaml)', 'nrs/sub/deep/f.yaml');
        Probe.Cell(Observer, 'list(nested.txt)', 'nested.txt');
        Probe.Cell(Observer, 'list(greeting.txt)', 'greeting.txt');
        Probe.Cell(Observer, 'list(ac-sample.json)', 'ac-sample.json');
        Probe.Cell(Observer, 'list(nrs/greeting.txt)', 'nrs/greeting.txt');
        Probe.Cell(Observer, 'list(dup.lrb)', 'dup.lrb');
        Probe.Cell(Observer, 'list(m/dup.lrb)', 'm/dup.lrb');
        Probe.Cell(Observer, 'list(n/dup.lrb)', 'n/dup.lrb');
        Probe.Cell(Observer, 'list(lrb/dup.lrb)', 'lrb/dup.lrb');
        Probe.Cell(Observer, 'list(lrb/m/dup.lrb)', 'lrb/m/dup.lrb');
        Probe.Cell(Observer, 'list(lrb/m/n/dup.lrb)', 'lrb/m/n/dup.lrb');
        Probe.Cell(Observer, 'list(only.lrb)', 'only.lrb');
        Probe.Cell(Observer, 'list(n/only.lrb)', 'n/only.lrb');
        Probe.Cell(Observer, 'list(Y17LayR1.rdl)', 'Y17LayR1.rdl');
        Probe.Cell(Observer, 'list(high-bytes.bin)', 'high-bytes.bin');
        Observer.Expect('<list(d.yaml)>', 'count=1 [nrs/sub/d.yaml]');
        Observer.Expect('<list(e.xml)>', 'count=1 [nrs/sub/e.xml]');
        Observer.Expect('<list(f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(sub/d.yaml)>', 'count=1 [nrs/sub/d.yaml]');
        Observer.Expect('<list(deep/f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(sub/deep/f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(nrs/sub/d.yaml)>', 'count=1 [nrs/sub/d.yaml]');
        Observer.Expect('<list(nrs/sub/deep/f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(nested.txt)>', 'count=1 [sub/nested.txt]');
        Observer.Expect('<list(greeting.txt)>', 'count=1 [greeting.txt]');
        Observer.Expect('<list(ac-sample.json)>', 'count=1 [ac-sample.json]');
        Observer.Expect('<list(nrs/greeting.txt)>', 'count=0');
        Observer.Expect('<list(dup.lrb)>', 'count=3 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(m/dup.lrb)>', 'count=1 [lrb/m/dup.lrb]');
        Observer.Expect('<list(n/dup.lrb)>', 'count=1 [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(lrb/dup.lrb)>', 'count=1 [lrb/dup.lrb]');
        Observer.Expect('<list(lrb/m/dup.lrb)>', 'count=1 [lrb/m/dup.lrb]');
        Observer.Expect('<list(lrb/m/n/dup.lrb)>', 'count=1 [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(only.lrb)>', 'count=1 [lrb/m/n/only.lrb]');
        Observer.Expect('<list(n/only.lrb)>', 'count=1 [lrb/m/n/only.lrb]');
        Observer.Expect('<list(Y17LayR1.rdl)>', 'count=1 [trl/Y17LayR1.rdl]');
        Observer.Expect('<list(high-bytes.bin)>', 'count=1 [y18/high-bytes.bin]');
        Observer.Verify();
    end;

    [Test]
    procedure Filter_Blanks()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Resource Probe";
    begin
        Probe.Cell(Observer, 'list(a.yaml )', 'a.yaml ');
        Probe.Cell(Observer, 'list( a.yaml)', ' a.yaml');
        Probe.Cell(Observer, 'list(a.yaml  )', 'a.yaml  ');
        Probe.Cell(Observer, 'list(nrs/a.yaml )', 'nrs/a.yaml ');
        Probe.Cell(Observer, 'list( nrs/a.yaml)', ' nrs/a.yaml');
        Probe.Cell(Observer, 'list(d.yaml )', 'd.yaml ');
        Probe.Cell(Observer, 'list( d.yaml)', ' d.yaml');
        Probe.Cell(Observer, 'list(f.yaml )', 'f.yaml ');
        Probe.Cell(Observer, 'list(nrs/sub/d.yaml )', 'nrs/sub/d.yaml ');
        Probe.Cell(Observer, 'list(dup.lrb )', 'dup.lrb ');
        Probe.Cell(Observer, 'list(* )', '* ');
        Probe.Cell(Observer, 'list(*.yaml )', '*.yaml ');
        Probe.Cell(Observer, 'list(d.yaml*)', 'd.yaml*');
        Probe.Cell(Observer, 'list(a.yaml<TAB>)', 'a.yaml' + Probe.Tab());
        Probe.Cell(Observer, 'list(a.yaml<CR><LF>)', 'a.yaml' + Probe.Cr() + Probe.Lf());
        Probe.Cell(Observer, 'list( )', ' ');
        Observer.Expect('<list(a.yaml )>', 'count=0');
        Observer.Expect('<list( a.yaml)>', 'count=0');
        Observer.Expect('<list(a.yaml  )>', 'count=0');
        Observer.Expect('<list(nrs/a.yaml )>', 'count=0');
        Observer.Expect('<list( nrs/a.yaml)>', 'count=0');
        Observer.Expect('<list(d.yaml )>', 'count=0');
        Observer.Expect('<list( d.yaml)>', 'count=0');
        Observer.Expect('<list(f.yaml )>', 'count=0');
        Observer.Expect('<list(nrs/sub/d.yaml )>', 'count=0');
        Observer.Expect('<list(dup.lrb )>', 'count=0');
        Observer.Expect('<list(* )>', 'count=0');
        Observer.Expect('<list(*.yaml )>', 'count=0');
        Observer.Expect('<list(d.yaml*)>', 'count=0');
        Observer.Expect('<list(a.yaml<TAB>)>', 'count=0');
        Observer.Expect('<list(a.yaml<CR><LF>)>', 'count=0');
        Observer.Expect('<list( )>', 'count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Filter_Backslash()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Resource Probe";
    begin
        Probe.Cell(Observer, 'list(nrs\a.yaml)', 'nrs\a.yaml');
        Probe.Cell(Observer, 'list(nrs\sub\d.yaml)', 'nrs\sub\d.yaml');
        Probe.Cell(Observer, 'list(sub\d.yaml)', 'sub\d.yaml');
        Probe.Cell(Observer, 'list(\a.yaml)', '\a.yaml');
        Probe.Cell(Observer, 'list(nrs\sub\deep\f.yaml)', 'nrs\sub\deep\f.yaml');
        Probe.Cell(Observer, 'list(d.yaml\)', 'd.yaml\');
        Probe.Cell(Observer, 'list(nrs/sub\d.yaml)', 'nrs/sub\d.yaml');
        Probe.Cell(Observer, 'list(nrs\*.yaml)', 'nrs\*.yaml');
        Probe.Cell(Observer, 'list(lrb\dup.lrb)', 'lrb\dup.lrb');
        Probe.Cell(Observer, 'list(lrb\m\dup.lrb)', 'lrb\m\dup.lrb');
        Probe.Cell(Observer, 'list(/a.yaml)', '/a.yaml');
        Probe.Cell(Observer, 'list(./a.yaml)', './a.yaml');
        Probe.Cell(Observer, 'list(nrs//a.yaml)', 'nrs//a.yaml');
        Probe.Cell(Observer, 'list(nrs/./a.yaml)', 'nrs/./a.yaml');
        Probe.Cell(Observer, 'list(nrs/../nrs/a.yaml)', 'nrs/../nrs/a.yaml');
        Probe.Cell(Observer, 'list(/nrs/a.yaml)', '/nrs/a.yaml');
        Probe.Cell(Observer, 'list(nrs/a.yaml/)', 'nrs/a.yaml/');
        Observer.Expect('<list(nrs\a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs\sub\d.yaml)>', 'count=0');
        Observer.Expect('<list(sub\d.yaml)>', 'count=0');
        Observer.Expect('<list(\a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs\sub\deep\f.yaml)>', 'count=0');
        Observer.Expect('<list(d.yaml\)>', 'count=0');
        Observer.Expect('<list(nrs/sub\d.yaml)>', 'count=0');
        Observer.Expect('<list(nrs\*.yaml)>', 'count=0');
        Observer.Expect('<list(lrb\dup.lrb)>', 'count=0');
        Observer.Expect('<list(lrb\m\dup.lrb)>', 'count=0');
        Observer.Expect('<list(/a.yaml)>', 'count=1 [nrs/a.yaml]');
        Observer.Expect('<list(./a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs//a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs/./a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs/../nrs/a.yaml)>', 'count=0');
        Observer.Expect('<list(/nrs/a.yaml)>', 'count=0');
        Observer.Expect('<list(nrs/a.yaml/)>', 'count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Filter_CaseWild()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Resource Probe";
    begin
        Probe.Cell(Observer, 'list(A.yaml)', 'A.yaml');
        Probe.Cell(Observer, 'list(D.YAML)', 'D.YAML');
        Probe.Cell(Observer, 'list(d.YAML)', 'd.YAML');
        Probe.Cell(Observer, 'list(upper.yaml)', 'upper.yaml');
        Probe.Cell(Observer, 'list(Upper.YAML)', 'Upper.YAML');
        Probe.Cell(Observer, 'list(Upper.yaml)', 'Upper.yaml');
        Probe.Cell(Observer, 'list(a.*)', 'a.*');
        Probe.Cell(Observer, 'list(d.*)', 'd.*');
        Probe.Cell(Observer, 'list(d.yam*)', 'd.yam*');
        Probe.Cell(Observer, 'list(*d.yaml)', '*d.yaml');
        Probe.Cell(Observer, 'list(*/d.yaml)', '*/d.yaml');
        Probe.Cell(Observer, 'list(*/sub/d.yaml)', '*/sub/d.yaml');
        Probe.Cell(Observer, 'list(sub/d*)', 'sub/d*');
        Probe.Cell(Observer, 'list(nrs/sub/d.yaml*)', 'nrs/sub/d.yaml*');
        Probe.Cell(Observer, 'list(*dup.lrb)', '*dup.lrb');
        Probe.Cell(Observer, 'list(lrb/*dup.lrb)', 'lrb/*dup.lrb');
        Probe.Cell(Observer, 'list(lrb/*/dup.lrb)', 'lrb/*/dup.lrb');
        Probe.Cell(Observer, 'list(*/*/dup.lrb)', '*/*/dup.lrb');
        Probe.Cell(Observer, 'list(*/*/*/dup.lrb)', '*/*/*/dup.lrb');
        Probe.Cell(Observer, 'list(d.y?ml)', 'd.y?ml');
        Probe.Cell(Observer, 'list(?.yaml)', '?.yaml');
        Probe.Cell(Observer, 'list(a.yaml*)', 'a.yaml*');
        Observer.Expect('<list(A.yaml)>', 'count=0');
        Observer.Expect('<list(D.YAML)>', 'count=0');
        Observer.Expect('<list(d.YAML)>', 'count=0');
        Observer.Expect('<list(upper.yaml)>', 'count=0');
        Observer.Expect('<list(Upper.YAML)>', 'count=1 [nrs/Upper.YAML]');
        Observer.Expect('<list(Upper.yaml)>', 'count=0');
        Observer.Expect('<list(a.*)>', 'count=0');
        Observer.Expect('<list(d.*)>', 'count=0');
        Observer.Expect('<list(d.yam*)>', 'count=0');
        Observer.Expect('<list(*d.yaml)>', 'count=2 [nrs/sub/d.yaml] [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*/d.yaml)>', 'count=2 [nrs/sub/d.yaml] [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*/sub/d.yaml)>', 'count=2 [nrs/sub/d.yaml] [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(sub/d*)>', 'count=0');
        Observer.Expect('<list(nrs/sub/d.yaml*)>', 'count=0');
        Observer.Expect('<list(*dup.lrb)>', 'count=3 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(lrb/*dup.lrb)>', 'count=3 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(lrb/*/dup.lrb)>', 'count=2 [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(*/*/dup.lrb)>', 'count=2 [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(*/*/*/dup.lrb)>', 'count=1 [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(d.y?ml)>', 'count=0');
        Observer.Expect('<list(?.yaml)>', 'count=0');
        Observer.Expect('<list(a.yaml*)>', 'count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Filter_StarSuffix()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Resource Probe";
    begin
        Probe.Cell(Observer, 'list(*a.yaml)', '*a.yaml');
        Probe.Cell(Observer, 'list(*b.yaml)', '*b.yaml');
        Probe.Cell(Observer, 'list(*c.xml)', '*c.xml');
        Probe.Cell(Observer, 'list(*e.xml)', '*e.xml');
        Probe.Cell(Observer, 'list(*f.yaml)', '*f.yaml');
        Probe.Cell(Observer, 'list(*x.yaml)', '*x.yaml');
        Probe.Cell(Observer, 'list(*p.lrb)', '*p.lrb');
        Probe.Cell(Observer, 'list(*.lrb)', '*.lrb');
        Probe.Cell(Observer, 'list(*d.y)', '*d.y');
        Probe.Cell(Observer, 'list(*/f.yaml)', '*/f.yaml');
        Probe.Cell(Observer, 'list(*/deep/f.yaml)', '*/deep/f.yaml');
        Probe.Cell(Observer, 'list(*deep*)', '*deep*');
        Probe.Cell(Observer, 'list(nrs/sub/*.yaml)', 'nrs/sub/*.yaml');
        Probe.Cell(Observer, 'list(lrb/*)', 'lrb/*');
        Probe.Cell(Observer, 'list(*n/only.lrb)', '*n/only.lrb');
        Probe.Cell(Observer, 'list(*m/dup.lrb)', '*m/dup.lrb');
        Probe.Cell(Observer, 'list(*dup.lrb*)', '*dup.lrb*');
        Probe.Cell(Observer, 'list(*dup)', '*dup');
        Probe.Cell(Observer, 'list(dup*)', 'dup*');
        Probe.Cell(Observer, 'list(only*)', 'only*');
        Observer.Expect('<list(*a.yaml)>', 'count=1 [nrs/a.yaml]');
        Observer.Expect('<list(*b.yaml)>', 'count=3 [nrs/b.yaml] [nrs/sub/d.yaml] [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*c.xml)>', 'count=1 [nrs/c.xml]');
        Observer.Expect('<list(*e.xml)>', 'count=1 [nrs/sub/e.xml]');
        Observer.Expect('<list(*f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*x.yaml)>', 'count=0');
        Observer.Expect('<list(*p.lrb)>', 'count=3 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(*.lrb)>', 'count=4 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb] [lrb/m/n/only.lrb]');
        Observer.Expect('<list(*d.y)>', 'count=0');
        Observer.Expect('<list(*/f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*/deep/f.yaml)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(*deep*)>', 'count=1 [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(nrs/sub/*.yaml)>', 'count=2 [nrs/sub/d.yaml] [nrs/sub/deep/f.yaml]');
        Observer.Expect('<list(lrb/*)>', 'count=4 [lrb/dup.lrb] [lrb/m/dup.lrb] [lrb/m/n/dup.lrb] [lrb/m/n/only.lrb]');
        Observer.Expect('<list(*n/only.lrb)>', 'count=1 [lrb/m/n/only.lrb]');
        Observer.Expect('<list(*m/dup.lrb)>', 'count=2 [lrb/m/dup.lrb] [lrb/m/n/dup.lrb]');
        Observer.Expect('<list(*dup.lrb*)>', 'count=0');
        Observer.Expect('<list(*dup)>', 'count=0');
        Observer.Expect('<list(dup*)>', 'count=0');
        Observer.Expect('<list(only*)>', 'count=0');
        Observer.Verify();
    end;

}

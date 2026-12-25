// CopyFilters of a Decimal filter with more digits than the stored value shows, on a field that a key sorts.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own table
// local object: the key on the Decimal field is what the tests check
table 73738 "LT CFG Dec Key"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Factor; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByFactor; Factor) { }
    }
}

codeunit 73723 "LT CFG Keyed Decimal Copy"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure KeyedEqual()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetRange(Factor, 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778>', L, 'KeyedEqual');
    end;

    [Test]
    procedure KeyedEqual_TargetHadFilter()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetRange(Factor, 1 / 3600000);
        T.SetRange(Factor, 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778>', L, 'KeyedEqual_TargetHadFilter');
    end;

    [Test]
    procedure KeyedRange()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetRange(Factor, 1 / 3600000, 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: 0.000000277777777778..0.000277777777777778> T 2 <Factor: 0.000000277777777778..0.000277777777777778>', L, 'KeyedRange');
    end;

    [Test]
    procedure KeyedRange_TargetHadFilter()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetRange(Factor, 1 / 3600000, 1000 / 3600000);
        T.SetRange(Factor, 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: 0.000000277777777778..0.000277777777777778> T 2 <Factor: 0.000000277777777778..0.000277777777777778>', L, 'KeyedRange_TargetHadFilter');
    end;

    [Test]
    procedure KeyedGreater()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetFilter(Factor, '>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: >0.000000277777777778> T 2 <Factor: >0.000000277777777778>', L, 'KeyedGreater');
    end;

    [Test]
    procedure KeyedGreater_TargetHadFilter()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetFilter(Factor, '>%1', 1 / 3600000);
        T.SetRange(Factor, 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: >0.000000277777777778> T 2 <Factor: >0.000000277777777778>', L, 'KeyedGreater_TargetHadFilter');
    end;

    [Test]
    procedure KeyedLess()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetFilter(Factor, '<%1', 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <0.000277777777777778> T 2 <Factor: <0.000277777777777778>', L, 'KeyedLess');
    end;

    [Test]
    procedure KeyedLess_TargetHadFilter()
    var
        S: Record "LT CFG Dec Key";
        T: Record "LT CFG Dec Key";
    begin
        Fill();
        S.SetFilter(Factor, '<%1', 1000 / 3600000);
        T.SetRange(Factor, 1000 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <0.000277777777777778> T 2 <Factor: <0.000277777777777778>', L, 'KeyedLess_TargetHadFilter');
    end;

    local procedure Fill()
    var
        R: Record "LT CFG Dec Key";
    begin
        R.DeleteAll();
        R.Id := 1; R.Factor := 1 / 3600000; R.Insert();
        R.Id := 2; R.Factor := 1000 / 3600000; R.Insert();
        R.Id := 3; R.Factor := 0; R.Insert();
        R.Id := 4; R.Factor := 1; R.Insert();
    end;
}

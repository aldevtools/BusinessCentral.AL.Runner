// Copy of an unkeyed Decimal filter alone: the first step of the measured cells in CopyFiltersDecimalFilters.al.
codeunit 79992 "Nb CFG Plain Decimal"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure DecRange_Stored_NoSelfCopy()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetRange(Factor, 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778>', L, 'DecRange_Stored_NoSelfCopy');
    end;

    [Test]
    procedure DecEqual_Stored_NoSelfCopy()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778>', L, 'DecEqual_Stored_NoSelfCopy');
    end;

    [Test]
    procedure DecGreater_Stored_NoSelfCopy()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: >0.000000277777777778> T 1 <Factor: >0.000000277777777778>', L, 'DecGreater_Stored_NoSelfCopy');
    end;

    [Test]
    procedure DecLess_Stored_NoSelfCopy()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '<%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: <0.000000277777777778> T 1 <Factor: <0.000000277777777778>', L, 'DecLess_Stored_NoSelfCopy');
    end;
}

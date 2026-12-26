// CopyFilters of a Decimal filter with more digits than the stored value shows.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own table
table 73720 "LT CFG Dec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Factor; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 73717 "LT CFG Decimal Filter Copy"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure DecRange_Stored()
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
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecRange_Stored');
    end;

    [Test]
    procedure DecRange_Stored_TargetHadSame()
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
        T.SetRange(Factor, 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecRange_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecRange_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetRange(Factor, 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecRange_Temp');
    end;

    [Test]
    procedure DecRange_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetRange(Factor, 1 / 3600000);
        T.SetRange(Factor, 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecRange_Temp_TargetHadSame');
    end;

    [Test]
    procedure DecEqual_Stored()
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
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecEqual_Stored');
    end;

    [Test]
    procedure DecEqual_Stored_TargetHadSame()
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
        T.SetFilter(Factor, '%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecEqual_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecEqual_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecEqual_Temp');
    end;

    [Test]
    procedure DecEqual_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '%1', 1 / 3600000);
        T.SetFilter(Factor, '%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: 0.000000277777777778> T 1 <Factor: 0.000000277777777778> self 3 <>', L, 'DecEqual_Temp_TargetHadSame');
    end;

    [Test]
    procedure DecNotEqual_Stored()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <>0.000000277777777778> T 2 <Factor: <>0.000000277777777778> self 3 <>', L, 'DecNotEqual_Stored');
    end;

    [Test]
    procedure DecNotEqual_Stored_TargetHadSame()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <>0.000000277777777778> T 2 <Factor: <>0.000000277777777778> self 3 <>', L, 'DecNotEqual_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecNotEqual_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <>0.000000277777777778> T 2 <Factor: <>0.000000277777777778> self 3 <>', L, 'DecNotEqual_Temp');
    end;

    [Test]
    procedure DecNotEqual_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.SetFilter(Factor, '<>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <>0.000000277777777778> T 2 <Factor: <>0.000000277777777778> self 3 <>', L, 'DecNotEqual_Temp_TargetHadSame');
    end;

    [Test]
    procedure DecGreater_Stored()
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
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: >0.000000277777777778> T 1 <Factor: >0.000000277777777778> self 3 <>', L, 'DecGreater_Stored');
    end;

    [Test]
    procedure DecGreater_Stored_TargetHadSame()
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
        T.SetFilter(Factor, '>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: >0.000000277777777778> T 1 <Factor: >0.000000277777777778> self 3 <>', L, 'DecGreater_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecGreater_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: >0.000000277777777778> T 1 <Factor: >0.000000277777777778> self 3 <>', L, 'DecGreater_Temp');
    end;

    [Test]
    procedure DecGreater_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '>%1', 1 / 3600000);
        T.SetFilter(Factor, '>%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: >0.000000277777777778> T 1 <Factor: >0.000000277777777778> self 3 <>', L, 'DecGreater_Temp_TargetHadSame');
    end;

    [Test]
    procedure DecLess_Stored()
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
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: <0.000000277777777778> T 1 <Factor: <0.000000277777777778> self 3 <>', L, 'DecLess_Stored');
    end;

    [Test]
    procedure DecLess_Stored_TargetHadSame()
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
        T.SetFilter(Factor, '<%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: <0.000000277777777778> T 1 <Factor: <0.000000277777777778> self 3 <>', L, 'DecLess_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecLess_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: <0.000000277777777778> T 1 <Factor: <0.000000277777777778> self 3 <>', L, 'DecLess_Temp');
    end;

    [Test]
    procedure DecLess_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<%1', 1 / 3600000);
        T.SetFilter(Factor, '<%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 1 <Factor: <0.000000277777777778> T 1 <Factor: <0.000000277777777778> self 3 <>', L, 'DecLess_Temp_TargetHadSame');
    end;

    [Test]
    procedure DecLessOrEqual_Stored()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <=0.000000277777777778> T 2 <Factor: <=0.000000277777777778> self 3 <>', L, 'DecLessOrEqual_Stored');
    end;

    [Test]
    procedure DecLessOrEqual_Stored_TargetHadSame()
    var
        S: Record "LT CFG Dec";
        T: Record "LT CFG Dec";
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        S.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <=0.000000277777777778> T 2 <Factor: <=0.000000277777777778> self 3 <>', L, 'DecLessOrEqual_Stored_TargetHadSame');
    end;

    [Test]
    procedure DecLessOrEqual_Temp()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <=0.000000277777777778> T 2 <Factor: <=0.000000277777777778> self 3 <>', L, 'DecLessOrEqual_Temp');
    end;

    [Test]
    procedure DecLessOrEqual_Temp_TargetHadSame()
    var
        S: Record "LT CFG Dec" temporary;
        T: Record "LT CFG Dec" temporary;
    begin
        L := '';
        S.DeleteAll();
        S.Id := 1; S.Factor := 1 / 3600000; S.Insert();
        S.Id := 2; S.Factor := 0; S.Insert();
        S.Id := 3; S.Factor := 1; S.Insert();
        T.Copy(S, true);
        S.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.SetFilter(Factor, '<=%1', 1 / 3600000);
        T.CopyFilters(S);
        L := 'S ' + Format(S.Count()) + ' <' + S.GetFilters() + '> T ' + Format(T.Count()) + ' <' + T.GetFilters() + '>';
        S.CopyFilters(S);
        L += ' self ' + Format(S.Count()) + ' <' + S.GetFilters() + '>';
        Assert.AreEqual('S 2 <Factor: <=0.000000277777777778> T 2 <Factor: <=0.000000277777777778> self 3 <>', L, 'DecLessOrEqual_Temp_TargetHadSame');
    end;
}

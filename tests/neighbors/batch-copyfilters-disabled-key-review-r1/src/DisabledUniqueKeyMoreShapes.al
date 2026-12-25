// A disabled unique key with IncludedFields, on Enum, DateTime, Time, BigInteger and Duration fields, clustered, and on a table another app declares.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-insert-method
// Scope: in-scope
// Fixtures used: Assert; own tables; support tables 60700, 60701
table 73715 "LT DKS Incl"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; Enabled = false; IncludedFields = Amount; }
    }
}

table 73717 "LT DKS Types"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; En; Enum "LT DKS Color") { }
        field(3; DTm; DateTime) { }
        field(4; Tm; Time) { }
        field(5; Big; BigInteger) { }
        field(6; Dur; Duration) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(KEn; En) { Unique = true; Enabled = false; }
        key(KDTm; DTm) { Unique = true; Enabled = false; }
        key(KTm; Tm) { Unique = true; Enabled = false; }
        key(KBig; Big) { Unique = true; Enabled = false; }
        key(KDur; Dur) { Unique = true; Enabled = false; }
    }
}

table 73718 "LT DKS Clus"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = false; }
        key(K; Name) { Unique = true; Enabled = false; Clustered = true; }
    }
}

enum 73710 "LT DKS Color"
{
    value(0; Red) { }
    value(1; Green) { }
}

codeunit 73714 "LT DKS Key Shapes"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure DisabledKeyIncludedFields()
    begin
        L := '';
        Incl();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'DisabledKeyIncludedFields');
    end;

    [Test]
    procedure TypeEnum_DisabledKey()
    begin
        L := '';
        TypeEnum();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'TypeEnum_DisabledKey');
    end;

    [Test]
    procedure TypeDateTime_DisabledKey()
    begin
        L := '';
        TypeDateTime();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'TypeDateTime_DisabledKey');
    end;

    [Test]
    procedure TypeTime_DisabledKey()
    begin
        L := '';
        TypeTime();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'TypeTime_DisabledKey');
    end;

    [Test]
    procedure TypeBigInteger_DisabledKey()
    begin
        L := '';
        TypeBigInteger();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'TypeBigInteger_DisabledKey');
    end;

    [Test]
    procedure TypeDuration_DisabledKey()
    begin
        L := '';
        TypeDuration();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'TypeDuration_DisabledKey');
    end;

    [Test]
    procedure ClusteredDisabledKey()
    begin
        L := '';
        Clus();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'ClusteredDisabledKey');
    end;

    [Test]
    procedure DependencyAppDisabledKey()
    begin
        L := '';
        Dep();
        Assert.AreEqual('insert Yes count 2; modify Yes; rename Yes count 2 old id there No | ', L, 'DependencyAppDisabledKey');
    end;

    [Test]
    procedure DependencyAppEnabledKey()
    begin
        L := '';
        DepEna();
        Assert.AreEqual('insert No count 1; modify No; rename raised DB:RecordExists: There is already a record in table LT DKS Dep Ena that has the same values in a unique index for the following fields: Name=''SAME'' | ', L, 'DependencyAppEnabledKey');
    end;

    local procedure Incl()
    var
        Row: Record "LT DKS Incl";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Amount := 1; Row.Insert();
        Row.Id := 2; Row.Name := 'SAME'; Row.Amount := 1; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Amount := 1; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Amount := 2; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Row.Amount := 1; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Amount := 1; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Amount := 2; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Row.Amount := 1; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure TypeEnum()
    var
        Row: Record "LT DKS Types";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure TypeDateTime()
    var
        Row: Record "LT DKS Types";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240115D, 101500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure TypeTime()
    var
        Row: Record "LT DKS Types";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 101500T; Row.Big := 6000000000L; Row.Dur := 7200000; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure TypeBigInteger()
    var
        Row: Record "LT DKS Types";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 5000000000L; Row.Dur := 7200000; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure TypeDuration()
    var
        Row: Record "LT DKS Types";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Row.Insert();
        Row.Id := 2; Row.En := Row.En::Red; Row.DTm := CreateDateTime(20240317D, 121500T); Row.Tm := 121500T; Row.Big := 7000000000L; Row.Dur := 10800000; Row.Insert();
        Row.Get(2); Row.En := Row.En::Green; Row.DTm := CreateDateTime(20240216D, 111500T); Row.Tm := 111500T; Row.Big := 6000000000L; Row.Dur := 3600000; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure Clus()
    var
        Row: Record "LT DKS Clus";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'SAME'; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure Dep()
    var
        Row: Record "LT DKS Dep Row";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'SAME'; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Ok := Row.Rename(9);
        N := Row.Count();
        L += '; rename ' + Format(Ok) + ' count ' + Format(N) + ' old id there ' + Format(Row.Get(2)) + ' | ';
    end;

    local procedure DepEna()
    var
        Row: Record "LT DKS Dep Ena";
        Ok: Boolean;
        N: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'SAME'; Ok := Row.Insert();
        L += 'insert ' + Format(Ok) + ' count ' + Format(Row.Count());
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME'; Ok := Row.Modify();
        L += '; modify ' + Format(Ok);
        Row.DeleteAll();
        Row.Id := 1; Row.Name := 'SAME'; Row.Insert();
        Row.Id := 2; Row.Name := 'OTHER'; Row.Insert();
        Row.Get(2); Row.Name := 'SAME';
        ClearLastError();
        asserterror Ok := Row.Rename(9);
        L += '; rename raised ' + GetLastErrorCode() + ': ' + GetLastErrorText() + ' | ';
    end;
}

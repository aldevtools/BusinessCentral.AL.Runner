// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-query-object
// Scope: in-scope
// Fixtures used: OuterFilterMissingRowObjects.al (tables 52073-52077, seed 52073), OuterFilterMissingRowQueries.al, Item, Item Vendor
// Probe: values observed on a BC 28.5 service tier with a standalone app; other versions are checked by the corpus CI matrix.
// Facts: a static or run-time filter on an outer-joined data item, and the row whose joined side is missing.
//   ColumnFilter, SetRange, SetFilter on the joined child (Left, Full): the missing row is judged as the type default value.
//   DataItemTableFilter: the missing row never passes. A filter on the parent of a Right or Full join: a row without a parent never passes.
// Each result is the list of rows as <parent>:<child Id>, Id 0 when there is no child, empty parent when there is no parent.

codeunit 52074 "LT OF Left Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seed: Codeunit "LT OF Seed";
        Assert: Codeunit Assert;

    local procedure Add(var Rows: Text; P: Code[20]; Cid: Integer)
    begin
        Rows += P + ':' + Format(Cid) + ' ';
    end;

    [Test]
    procedure F_Code_ConstBlank()
    var
        Q: Query "LT OF F C Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_ConstX()
    var
        Q: Query "LT OF F C ConstX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_NotX()
    var
        Q: Query "LT OF F C NeX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Integer_Zero()
    var
        Q: Query "LT OF F I Zero";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Integer_One()
    var
        Q: Query "LT OF F I One";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Boolean_False()
    var
        Q: Query "LT OF F B False";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Boolean_True()
    var
        Q: Query "LT OF F B True";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Option_Blank()
    var
        Q: Query "LT OF F O Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Option_X()
    var
        Q: Query "LT OF F O ConstX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Enum_Blank()
    var
        Q: Query "LT OF F E Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Enum_X()
    var
        Q: Query "LT OF F E ConstX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Text_ConstBlank()
    var
        Q: Query "LT OF F T Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Text_ConstX()
    var
        Q: Query "LT OF F T ConstX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Date_NotBlank()
    var
        Q: Query "LT OF F D Ne0D";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_LinkField_ConstBlank()
    var
        Q: Query "LT OF F Link Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_FilterBlank()
    var
        Q: Query "LT OF F C FilterBlank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_BlankOrX()
    var
        Q: Query "LT OF F C BlankOrX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_UpToX()
    var
        Q: Query "LT OF F C UpToX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 V:2 ', R, 'rows');
    end;

    [Test]
    procedure F_Code_NotBlank()
    var
        Q: Query "LT OF F C NeBlank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure Column_Code_ConstBlank()
    var
        Q: Query "LT OF C C Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Column_Integer_Zero()
    var
        Q: Query "LT OF C I Zero";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure TableFilter_Code_ConstBlank()
    var
        Q: Query "LT OF T C Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 ', R, 'rows');
    end;

    [Test]
    procedure TableFilter_Code_NotX()
    var
        Q: Query "LT OF T C NeX";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 ', R, 'rows');
    end;

    [Test]
    procedure TableFilter_Integer_Zero()
    var
        Q: Query "LT OF T I Zero";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 ', R, 'rows');
    end;

    [Test]
    procedure Both_TableFilterAndFilterElement()
    var
        Q: Query "LT OF Both T F";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 ', R, 'rows');
    end;

    [Test]
    procedure Both_TwoFilterElements()
    var
        Q: Query "LT OF Both F F";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Both_DefaultMatchesOnlyOneFilter()
    var
        Q: Query "LT OF Both F Col1";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('', R, 'rows');
    end;

    [Test]
    procedure DefaultJoin_FilterElement_Blank()
    var
        Q: Query "LT OF Def F C Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure DefaultJoin_TableFilter_Blank()
    var
        Q: Query "LT OF Def T C Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 ', R, 'rows');
    end;
}

codeunit 52075 "LT OF Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seed: Codeunit "LT OF Seed";
        Assert: Codeunit Assert;

    local procedure Add(var Rows: Text; P: Code[20]; Cid: Integer)
    begin
        Rows += P + ':' + Format(Cid) + ' ';
    end;

    [Test]
    procedure Nested_FilterOnMiddleItem()
    var
        Q: Query "LT OF Nest Mid F";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Nested_FilterOnLeafItem()
    var
        Q: Query "LT OF Nest Leaf F";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Nested_TableFilterOnMiddleItem()
    var
        Q: Query "LT OF Nest Mid T";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 ', R, 'rows');
    end;

    [Test]
    procedure CrossJoinBetween_FilterElement_Blank()
    var
        Q: Query "LT OF Cross F";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Right_ParentFilter_Blank()
    var
        Q: Query "LT OF Right Par Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('', R, 'rows');
    end;

    [Test]
    procedure Right_ParentFilter_NotD()
    var
        Q: Query "LT OF Right Par NeD";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure Right_ChildFilter_Blank()
    var
        Q: Query "LT OF Right Child Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual(':3 D:1 ', R, 'rows');
    end;

    [Test]
    procedure Full_ChildFilter_Blank()
    var
        Q: Query "LT OF Full Child Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual(':3 D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Full_ChildTableFilter_Blank()
    var
        Q: Query "LT OF Full Child TF";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual(':3 D:1 ', R, 'rows');
    end;

    [Test]
    procedure Full_ParentFilter_Blank()
    var
        Q: Query "LT OF Full Par Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('', R, 'rows');
    end;

    [Test]
    procedure Full_ChildLinkField_Blank()
    var
        Q: Query "LT OF Full Link Blank";
        R: Text;
    begin
        Seed.Seed(); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Code_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FC, ''); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Code_X()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FC, 'X'); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('V:2 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Text_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FT, ''); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Integer_Zero()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FI, 0); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Boolean_False()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FB, false); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Option_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FO, 0); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Enum_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FE, Enum::"LT OF Kind"::" "); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_Date_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FD, 0D); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_LinkField_Blank()
    var
        Q: Query "LT OF Run Time";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(FLink, ''); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure RunTime_ReplacesStaticFilter()
    var
        Q: Query "LT OF Run Over Static";
        R: Text;
    begin
        Seed.Seed(); Q.SetRange(Fx, ''); Q.Open(); while Q.Read() do Add(R, Q.P, Q.Cid);
        Assert.AreEqual('D:1 M:0 N:0 ', R, 'rows');
    end;

    [Test]
    procedure Item_ReportedQuery()
    var
        Q: Query "LT OF Item Reported";
        R: Text;
    begin
        Seed.SeedItems(); Q.SetFilter(ItemNo, 'ZZ12454*'); Q.Open(); while Q.Read() do R += Q.ItemNo + ':' + Q.Vend + ' ';
        Assert.AreEqual('ZZ12454-N: ', R, 'rows');
    end;

    [Test]
    procedure Item_ColumnElement()
    var
        Q: Query "LT OF Item Column";
        R: Text;
    begin
        Seed.SeedItems(); Q.SetFilter(ItemNo, 'ZZ12454*'); Q.Open(); while Q.Read() do R += Q.ItemNo + ':' + Q.Vend + ' ';
        Assert.AreEqual('ZZ12454-N: ', R, 'rows');
    end;

    [Test]
    procedure Item_TableFilter()
    var
        Q: Query "LT OF Item TF";
        R: Text;
    begin
        Seed.SeedItems(); Q.SetFilter(ItemNo, 'ZZ12454*'); Q.Open(); while Q.Read() do R += Q.ItemNo + ':' + Q.Vend + ' ';
        Assert.AreEqual('', R, 'rows');
    end;

    [Test]
    procedure Item_CrossJoinBetween()
    var
        Q: Query "LT OF Item Cross";
        R: Text;
    begin
        Seed.SeedItems(); Q.SetFilter(ItemNo, 'ZZ12454*'); Q.Open(); while Q.Read() do R += Q.ItemNo + ':' + Q.Vend + ' ';
        Assert.AreEqual('ZZ12454-N: ', R, 'rows');
    end;
}

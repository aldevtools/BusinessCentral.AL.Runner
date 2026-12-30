// Queries of OuterFilterMissingRow.al. Name: where the filter is (F = filter element, C = column element, T =
// DataItemTableFilter), then the field and the filter.

query 52080 "LT OF F C Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52081 "LT OF F C ConstX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const('X'); } column(Cid; Id) { } } } }
}

query 52082 "LT OF F C NeX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = filter(<> 'X'); } column(Cid; Id) { } } } }
}

query 52083 "LT OF F I Zero"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; I) { ColumnFilter = Fx = const(0); } column(Cid; Id) { } } } }
}

query 52084 "LT OF F B False"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; B) { ColumnFilter = Fx = const(false); } column(Cid; Id) { } } } }
}

query 52085 "LT OF F O Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; O) { ColumnFilter = Fx = const(" "); } column(Cid; Id) { } } } }
}

query 52086 "LT OF F E Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; E) { ColumnFilter = Fx = const(" "); } column(Cid; Id) { } } } }
}

query 52087 "LT OF F Link Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; ParentNo) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52088 "LT OF F T Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; T) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52089 "LT OF F T ConstX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; T) { ColumnFilter = Fx = const('X'); } column(Cid; Id) { } } } }
}

query 52090 "LT OF F I One"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; I) { ColumnFilter = Fx = const(1); } column(Cid; Id) { } } } }
}

query 52091 "LT OF F B True"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; B) { ColumnFilter = Fx = const(true); } column(Cid; Id) { } } } }
}

query 52092 "LT OF F O ConstX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; O) { ColumnFilter = Fx = const(X); } column(Cid; Id) { } } } }
}

query 52093 "LT OF F E ConstX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; E) { ColumnFilter = Fx = const(X); } column(Cid; Id) { } } } }
}

query 52094 "LT OF C C Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52095 "LT OF C I Zero"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        column(Fx; I) { ColumnFilter = Fx = const(0); } column(Cid; Id) { } } } }
}

query 52096 "LT OF T C Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = C = const(''); column(Cid; Id) { } } } }
}

query 52097 "LT OF T C NeX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = C = filter(<> 'X'); column(Cid; Id) { } } } }
}

query 52098 "LT OF T I Zero"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = I = const(0); column(Cid; Id) { } } } }
}

query 52099 "LT OF F D Ne0D"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; D) { ColumnFilter = Fx = filter(<> 0D); } column(Cid; Id) { } } } }
}

query 52100 "LT OF F C FilterBlank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = filter(''); } column(Cid; Id) { } } } }
}

query 52101 "LT OF F C BlankOrX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = filter('' | 'X'); } column(Cid; Id) { } } } }
}

query 52102 "LT OF F C UpToX"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = filter(.. 'X'); } column(Cid; Id) { } } } }
}

query 52103 "LT OF F C NeBlank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = filter(<> ''); } column(Cid; Id) { } } } }
}

query 52104 "LT OF Both T F"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = C = const(''); filter(Fx; I) { ColumnFilter = Fx = const(0); } column(Cid; Id) { } } } }
}

query 52105 "LT OF Both F F"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } filter(Fy; I) { ColumnFilter = Fy = const(0); }
        column(Cid; Id) { } } } }
}

query 52106 "LT OF Both F Col1"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Fy; I) { ColumnFilter = Fy = const(1); }
        column(Cid; Id) { } } } }
}

query 52107 "LT OF Def F C Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52108 "LT OF Def T C Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No;
        DataItemTableFilter = C = const(''); column(Cid; Id) { } } } }
}

query 52109 "LT OF Nest Mid F"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Mid; "LT OF Mid") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(M; No) { }
        dataitem(Leaf; "LT OF Leaf") { DataItemLink = MidNo = Mid.No; SqlJoinType = LeftOuterJoin; column(Cid; Id) { } } } } }
}

query 52110 "LT OF Nest Leaf F"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Mid; "LT OF Mid") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin; column(M; No) { }
        dataitem(Leaf; "LT OF Leaf") { DataItemLink = MidNo = Mid.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } } }
}

query 52111 "LT OF Nest Mid T"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Mid; "LT OF Mid") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = C = const(''); column(M; No) { }
        dataitem(Leaf; "LT OF Leaf") { DataItemLink = MidNo = Mid.No; SqlJoinType = LeftOuterJoin; column(Cid; Id) { } } } } }
}

query 52112 "LT OF Cross F"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(CrossRow; "LT OF Cross") {
        SqlJoinType = CrossJoin; column(K; No) { }
        dataitem(Child; "LT OF Child") { DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } } }
}

query 52113 "LT OF Right Par Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { filter(Fx; No) { ColumnFilter = Fx = const(''); } column(P; No) { }
        dataitem(Child; "LT OF Child") { DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin; column(Cid; Id) { } } } }
}

query 52114 "LT OF Right Par NeD"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { filter(Fx; No) { ColumnFilter = Fx = filter(<> 'D'); } column(P; No) { }
        dataitem(Child; "LT OF Child") { DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin; column(Cid; Id) { } } } }
}

query 52115 "LT OF Right Child Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = RightOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52116 "LT OF Full Child Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52117 "LT OF Full Child TF"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        DataItemTableFilter = C = const(''); column(Cid; Id) { } } } }
}

query 52118 "LT OF Full Par Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { filter(Fx; No) { ColumnFilter = Fx = const(''); } column(P; No) { }
        dataitem(Child; "LT OF Child") { DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin; column(Cid; Id) { } } } }
}

query 52119 "LT OF Full Link Blank"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = FullOuterJoin;
        filter(Fx; ParentNo) { ColumnFilter = Fx = const(''); } column(Cid; Id) { } } } }
}

query 52120 "LT OF Run Time"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(FC; C) { } filter(FT; T) { } filter(FI; I) { } filter(FB; B) { } filter(FO; O) { } filter(FE; E) { }
        filter(FD; D) { } filter(FLink; ParentNo) { } column(Cid; Id) { } } } }
}

query 52121 "LT OF Run Over Static"
{
    OrderBy = ascending(P), ascending(Cid);
    elements { dataitem(Parent; "LT OF Parent") { column(P; No) { } dataitem(Child; "LT OF Child") {
        DataItemLink = ParentNo = Parent.No; SqlJoinType = LeftOuterJoin;
        filter(Fx; C) { ColumnFilter = Fx = const('X'); } column(Cid; Id) { } } } }
}

query 52122 "LT OF Item Reported"
{
    OrderBy = ascending(ItemNo), ascending(Vend);
    elements { dataitem(Item; Item) { column(ItemNo; "No.") { } dataitem(ItemVendor; "Item Vendor") {
        DataItemLink = "Item No." = Item."No."; SqlJoinType = LeftOuterJoin;
        filter(JoinedItemNo; "Item No.") { ColumnFilter = JoinedItemNo = const(''); } column(Vend; "Vendor No.") { } } } }
}

query 52123 "LT OF Item Column"
{
    OrderBy = ascending(ItemNo), ascending(Vend);
    elements { dataitem(Item; Item) { column(ItemNo; "No.") { } dataitem(ItemVendor; "Item Vendor") {
        DataItemLink = "Item No." = Item."No."; SqlJoinType = LeftOuterJoin;
        column(JoinedItemNo; "Item No.") { ColumnFilter = JoinedItemNo = const(''); } column(Vend; "Vendor No.") { } } } }
}

query 52124 "LT OF Item TF"
{
    OrderBy = ascending(ItemNo), ascending(Vend);
    elements { dataitem(Item; Item) { column(ItemNo; "No.") { } dataitem(ItemVendor; "Item Vendor") {
        DataItemLink = "Item No." = Item."No."; SqlJoinType = LeftOuterJoin;
        DataItemTableFilter = "Item No." = const(''); column(Vend; "Vendor No.") { } } } }
}

query 52125 "LT OF Item Cross"
{
    OrderBy = ascending(ItemNo), ascending(Vend);
    elements { dataitem(Item; Item) { column(ItemNo; "No.") { } dataitem(CrossRow; "LT OF Cross") {
        SqlJoinType = CrossJoin; column(K; No) { }
        dataitem(ItemVendor; "Item Vendor") { DataItemLink = "Item No." = Item."No."; SqlJoinType = LeftOuterJoin;
        filter(JoinedItemNo; "Item No.") { ColumnFilter = JoinedItemNo = const(''); } column(Vend; "Vendor No.") { } } } } }
}

// The shapes next to a static ColumnFilter whose run-time filter SetRange(Column) removes (issue 11363).
table 50100 "NCF Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Contact; Code[10]) { }
        field(3; Kind; Integer) { }
        field(4; Amount; Decimal) { }
        field(5; Descr; Text[20]) { }
        field(6; Links; Integer) { FieldClass = FlowField; CalcFormula = count("NCF Link" where(Contact = field(Contact))); }
        field(8; Grp; Integer) { }
        field(7; Weight; Decimal) { FieldClass = FlowField; CalcFormula = sum("NCF Link".Load where(Contact = field(Contact))); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "NCF Link"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Contact; Code[10]) { }
        field(3; Load; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 50100 "NCF Code Const"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
        }
    }
}

query 50101 "NCF Integer Filter"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = filter(> 1 & < 4); }
            filter(IdF; Id) { ColumnFilter = IdF = const(2); }
        }
    }
}

query 50102 "NCF Integer Const"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = const(1); }
        }
    }
}

query 50103 "NCF Code Filter"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = filter('C1' | 'C9'); }
        }
    }
}

query 50104 "NCF Decimal Filter"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Amount; Amount) { ColumnFilter = Amount = filter(> 15); }
        }
    }
}

query 50105 "NCF Text Const"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Descr; Descr) { ColumnFilter = Descr = const('one'); }
        }
    }
}

query 50106 "NCF Table Filter Too"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            DataItemTableFilter = Kind = filter(< 4);
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
        }
    }
}

query 50107 "NCF FlowField"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Links; Links) { ColumnFilter = Links = filter(> 0); }
        }
    }
}

query 50108 "NCF Trigger"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
        }
    }

    trigger OnBeforeOpen()
    begin
        CurrQuery.SetRange(Contact, 'C2');
        CurrQuery.SetRange(Contact);
    end;
}

query 50109 "NCF Two Columns"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            column(Kind; Kind) { ColumnFilter = Kind = filter(< 4); }
        }
    }
}

query 50110 "NCF Later Column"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            column(Kind; Kind) { }
        }
    }
}

query 50111 "NCF Count"
{
    QueryType = Normal;
    OrderBy = ascending(Contact);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Contact; Contact) { }
            column(Qty) { Method = Count; ColumnFilter = Qty = filter(> 1); }
        }
    }
}

query 50112 "NCF Sum"
{
    QueryType = Normal;
    OrderBy = ascending(Contact);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Contact; Contact) { }
            column(Total; Amount) { Method = Sum; ColumnFilter = Total = filter(> 35); }
        }
    }
}

query 50113 "NCF Plain In Group"
{
    QueryType = Normal;
    OrderBy = ascending(Contact);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            column(Qty) { Method = Count; }
        }
    }
}

query 50114 "NCF Joined"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            dataitem(L; "NCF Link")
            {
                DataItemLink = Contact = R.Contact;
                SqlJoinType = InnerJoin;
                column(LinkId; Id) { }
            }
        }
    }
}

query 50115 "NCF Count And Sum"
{
    QueryType = Normal;
    OrderBy = ascending(Contact);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Contact; Contact) { }
            column(Qty) { Method = Count; ColumnFilter = Qty = filter(> 1); }
            column(Total; Amount) { Method = Sum; }
        }
    }
}

query 50116 "NCF Integer Filter Alone"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = filter(> 1 & < 4); }
        }
    }
}

query 50117 "NCF Decimal Table Filter"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            DataItemTableFilter = Kind = const(2);
            column(Id; Id) { }
            column(Amount; Amount) { ColumnFilter = Amount = filter(> 25); }
        }
    }
}

query 50118 "NCF Sum FlowField"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Weight; Weight) { ColumnFilter = Weight = filter(> 5); }
        }
    }
}

query 50119 "NCF Inner Join"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            dataitem(L; "NCF Link")
            {
                DataItemLink = Contact = R.Contact;
                SqlJoinType = InnerJoin;
                column(LinkId; Id) { }
                column(Weight; Load) { ColumnFilter = Weight = filter(> 5); }
            }
        }
    }
}

query 50120 "NCF Left Join"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Contact; Contact) { ColumnFilter = Contact = const('C1'); }
            dataitem(L; "NCF Link")
            {
                DataItemLink = Contact = R.Contact;
                SqlJoinType = LeftOuterJoin;
                column(LinkId; Id) { }
                column(Weight; Load) { ColumnFilter = Weight = filter(> 5); }
            }
        }
    }
}

query 50121 "NCF Integer Filter Group"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = filter(> 1 & < 4); }
            filter(GrpF; Grp) { ColumnFilter = GrpF = const(0); }
        }
    }
}

query 50122 "NCF One Field Twice"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = filter(> 1); }
            filter(KindF; Kind) { ColumnFilter = KindF = const(3); }
        }
    }
}

query 50123 "NCF Flow Without"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Weight; Weight) { }
        }
    }
}

query 50124 "NCF Count Flow Without"
{
    QueryType = Normal;
    OrderBy = ascending(Id);
    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            column(Links; Links) { }
        }
    }
}

query 50125 "NCF Two Elements"
{
    QueryType = Normal;

    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Id; Id) { }
            filter(GrpF; Grp) { ColumnFilter = GrpF = const(9); }
            filter(ContactF; Contact) { ColumnFilter = ContactF = const('C1'); }
        }
    }
}

query 50126 "NCF First Column"
{
    QueryType = Normal;

    elements
    {
        dataitem(R; "NCF Row")
        {
            column(Kind; Kind) { ColumnFilter = Kind = filter(> 1 & < 4); }
            filter(GrpF; Grp) { ColumnFilter = GrpF = const(0); }
        }
    }
}

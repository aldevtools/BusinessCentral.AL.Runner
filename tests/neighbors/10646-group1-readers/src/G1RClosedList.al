// The edges of the two closed lists in xmlports/measured_elements.rs. The expected values of the three served tests are the BC 28.5
// results of the cells B_FTD_C (cut to the elements used here; F holds the parent's Id), V_TopWhere_KeyVal and V_LinkWhere_KeyVal.
// Order_LinkedOnce has the element of the TabLF_OO_DescV_None rows of "REC FG1 R10 Element Row Tests" Linked_DescV_None. The three
// KeptAsMain tests have no served cell and keep main's answer (the MaxOccurs = Unbounded one is refused before its first row).
codeunit 98019 "G1L Tests"
{
    Subtype = Test;

    [Test]
    procedure Break_FieldAfterIsNotPassed()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Break Field";
        OutS: OutStream;
    begin
        S.Fill(3);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob),
            '| P1 preC C11 C12 C13 C21 C22 C23 C31 C32 C33 F A | P2 preC | P3 preC C11 C12 C13 C21 C22 C23 C31 C32 C33 F A Z ' +
            '#<R><P><K>1</K>' + Rows() + '<F>1</F><A>a</A></P><P><K>2</K></P><P><K>3</K>' + Rows() +
            '<F>3</F><A>a</A></P><Z>z</Z></R>');
    end;

    [Test]
    procedure KeptAsMain_BreakBelowParentWithMinOccurs()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Break Zero Parent";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'preC A #<R><P><K>1</K><A>a</A></P></R>');
    end;

    [Test]
    procedure Order_WithWhereAtTop()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        V: Record "G1W Row";
        X: XmlPort "G1L Top Where";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Id No) #<R><C><I>22</I></C><C><I>21</I></C><C><I>12</I></C><C><I>11</I></C></R>');
    end;

    [Test]
    procedure Order_WithWhereLinked()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        V: Record "G1W Row";
        X: XmlPort "G1L Link Where";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob),
            'pre(Id No) pre(Id No) #<R><P><K>1</K><C><I>12</I></C><C><I>11</I></C></P>' +
            '<P><K>2</K><C><I>22</I></C><C><I>21</I></C></P></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderWithWhereBelowUnlinkedTable()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        V: Record "G1W Row";
        X: XmlPort "G1L Nested Where";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Val Yes) #<R><P><K>1</K><C><I>11</I></C><C><I>12</I></C></P></R>');
    end;

    [Test]
    procedure Order_LinkedOnce()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Linked Once";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'row13 A row23 A #<R><P><K>1</K><C><I>13</I></C><A>a</A></P><P><K>2</K><C><I>23</I></C><A>a</A></P></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderLinkedOnceCallerKey()
    var
        R: Record "G1W Row";
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Linked Once";
        OutS: OutStream;
    begin
        S.Fill(2);
        // By Val the first row is x1, by the primary key descending it is x3.
        R.Get(13);
        R.Val := 5;
        R.Modify();
        R.Get(23);
        R.Val := 5;
        R.Modify();
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'row11 A row21 A #<R><P><K>1</K><C><I>11</I></C><A>a</A></P><P><K>2</K><C><I>21</I></C><A>a</A></P></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderLinkedOnceCallerKeyDesc()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Linked Once";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        V.Ascending(false);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'row12 A row22 A #<R><P><K>1</K><C><I>12</I></C><A>a</A></P><P><K>2</K><C><I>22</I></C><A>a</A></P></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderCallerFilter()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Top Desc";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetRange(Id, 11, 12);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Id Yes) #<R><C><I>11</I></C><C><I>12</I></C></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderCallerFilterGroup5()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Top Desc";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        // The number of the view's own filter group, used by the caller.
        V.FilterGroup(5);
        V.SetRange(Id, 11, 12);
        V.FilterGroup(0);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Id Yes) #<R><C><I>11</I></C><C><I>12</I></C></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderLinkedOnceCallerFilterGroup5()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Linked Once";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.FilterGroup(5);
        V.SetRange(Id, 11, 22);
        V.FilterGroup(0);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'row11 A row21 A #<R><P><K>1</K><C><I>11</I></C><A>a</A></P><P><K>2</K><C><I>21</I></C><A>a</A></P></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderAscNestedCallerDesc()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Nested Asc";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.Ascending(false);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'none: an order(ascending) below a table element was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderNestedParentTriggerKey_OneParent()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Parent Sets Key";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'none: a key set by the parent before the only pass was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderNestedParentTriggerFilter_OneParent()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Parent Sets Filter";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'none: a filter set by the parent before the only pass was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderNestedParentTriggerKey()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Parent Sets Key";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'none: a key set by the parent before the first pass was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderNestedParentTriggerFilter()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Parent Sets Filter";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'none: a filter set by the parent before the first pass was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderLinkNoFieldsParentTriggerFilter()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Link Parent Filter";
        OutS: OutStream;
    begin
        S.Fill(2);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'none: a filter set by the parent before the first pass was not measured');
    end;

    [Test]
    procedure KeptAsMain_OrderMarkedOnlyInPreXmlPort()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Top Marked";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Id Yes) #<R><C><I>11</I></C><C><I>12</I></C></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderCallerAdHocKey()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Top Desc";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Flag);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Flag Yes) #<R><C><I>11</I></C><C><I>12</I></C><C><I>13</I></C></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderCallerSetAscending()
    var
        V: Record "G1W Row";
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1E Top Desc";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        V.SetCurrentKey(Val);
        V.SetAscending(Val, false);
        X.SetTableView(V);
        X.Export();
        Saw(S.Finish(Blob), 'pre(Val No) #<R><C><I>12</I></C><C><I>11</I></C><C><I>13</I></C></R>');
    end;

    [Test]
    procedure KeptAsMain_OrderLinkedOnceUnbounded()
    var
        Blob: Record "G1C Blob" temporary;
        S: Codeunit "G1E Set";
        X: XmlPort "G1L Linked Unbounded";
        OutS: OutStream;
    begin
        S.Fill(1);
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        X.SetDestination(OutS);
        X.Export();
        Saw(S.Finish(Blob), 'row13 row12 row11 A #<R><P><K>1</K><C><I>13</I></C><C><I>12</I></C><C><I>11</I></C><A>a</A></P></R>');
    end;

    local procedure Rows(): Text
    var
        Doc: Text;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 3 do
            for J := 1 to 3 do
                Doc += '<C><CI>' + Format(I * 10 + J) + '</CI></C>';
        exit(Doc);
    end;

    local procedure Saw(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('saw %1', Got);
    end;
}

xmlport 98022 "G1L Break Field"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(CI; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('preC');
                        if P.Id = 2 then
                            currXMLport.Break();
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('C' + Format(C.Id));
                    end;
                }
                fieldelement(F; P.Id)
                {
                    trigger OnBeforePassField()
                    begin
                        S.Add('F');
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    S.Add('| P' + Format(P.Id));
                end;
            }
            textelement(Z)
            {
                trigger OnBeforePassVariable()
                begin
                    S.Add('Z');
                    Z := 'z';
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98023 "G1L Break Zero Parent"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                MinOccurs = Zero;
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    fieldelement(CI; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('preC');
                        currXMLport.Break();
                    end;

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('C' + Format(C.Id));
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98024 "G1L Top Where"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(C; "G1W Row")
            {
                SourceTableView = order(descending) where(Val = filter(> 1));
                fieldelement(I; C.Id) { }

                trigger OnPreXmlItem()
                begin
                    S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98025 "G1L Link Where"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    LinkTable = P;
                    LinkFields = ParentId = field(Id);
                    SourceTableView = order(descending) where(Val = filter(> 1));
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98029 "G1L Top Marked"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(C; "G1W Row")
            {
                SourceTableView = order(descending);
                fieldelement(I; C.Id) { }

                trigger OnPreXmlItem()
                begin
                    S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                end;
            }
        }
    }

    trigger OnPreXmlPort()
    begin
        C.Get(11);
        C.Mark(true);
        C.Get(12);
        C.Mark(true);
        C.MarkedOnly(true);
    end;

    var
        S: Codeunit "G1E Set";
}

xmlport 98027 "G1L Linked Once"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Once;
                    LinkTable = P;
                    LinkFields = ParentId = field(Id);
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('row' + Format(C.Id));
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98028 "G1L Linked Unbounded"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    MinOccurs = Once;
                    MaxOccurs = Unbounded;
                    LinkTable = P;
                    LinkFields = ParentId = field(Id);
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnAfterGetRecord()
                    begin
                        S.Add('row' + Format(C.Id));
                    end;
                }
                textelement(A)
                {
                    trigger OnBeforePassVariable()
                    begin
                        S.Add('A');
                        A := 'a';
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98030 "G1L Nested Asc"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    SourceTableView = order(ascending);
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98031 "G1L Parent Sets Key"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre(' + C.CurrentKey() + ')');
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    C.SetCurrentKey(Flag);
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98032 "G1L Parent Sets Filter"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre');
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    C.FilterGroup(5);
                    C.SetRange(Id, 11, 22);
                    C.FilterGroup(0);
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98033 "G1L Link Parent Filter"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    LinkTable = P;
                    SourceTableView = order(descending);
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre');
                    end;
                }

                trigger OnAfterGetRecord()
                begin
                    C.FilterGroup(5);
                    C.SetRange(Id, 11, 22);
                    C.FilterGroup(0);
                end;
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

xmlport 98026 "G1L Nested Where"
{
    Direction = Export;
    UseRequestPage = false;
    Encoding = UTF8;
    schema
    {
        textelement(R)
        {
            tableelement(P; "G1W Par")
            {
                fieldelement(K; P.Id) { }
                tableelement(C; "G1W Row")
                {
                    SourceTableView = order(descending) where(Val = filter(> 1));
                    fieldelement(I; C.Id) { }

                    trigger OnPreXmlItem()
                    begin
                        S.Add('pre(' + C.CurrentKey() + ' ' + Format(C.Ascending()) + ')');
                    end;
                }
            }
        }
    }

    var
        S: Codeunit "G1E Set";
}

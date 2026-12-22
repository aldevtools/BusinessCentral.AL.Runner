// Neighbors of a Word-layout report with nested data items whose top-level item yields no row, saved by Report.SaveAs as Pdf
// (al-runner issue 9266; corpus pull request 1717, reports/layouts-word-render/WrSaveAsNestedNoRows.al). The reports
// 97301-97305, 97315 and 97316 are the ones the probe measures; the others change one fact each.
table 97300 "NBN Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// The probe's "nested, rows": a parent and a child, one row each.
report 97301 "NBN Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnRows.docx';
        }
    }
}

// The probe's "nested, no rows": the parent breaks in OnPreDataItem.
report 97302 "NBN No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnNoRows.docx';
        }
    }
}

// The probe's "nested, child empty": only the child breaks.
report 97303 "NBN Child Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }

                trigger OnPreDataItem()
                begin
                    CurrReport.Break();
                end;
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnChildEmpty.docx';
        }
    }
}

// The probe's "three levels, no rows": a parent, a child and a grandchild; the parent breaks.
report 97304 "NBN Three No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
                dataitem(G; Integer)
                {
                    DataItemTableView = where(Number = const(1));
                    column(GNum; Number) { }
                }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnThreeNoRows.docx';
        }
    }
}

// The probe's "table empty": no rows because the parent's table of the app is empty (no trigger, no view).
report 97305 "NBN Empty Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; "NBN Row")
        {
            column(PCode; Code) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnEmptyTable.docx';
        }
    }
}

// The parent breaks only under a condition that holds.
report 97306 "NBN Conditional Break"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                if not Seen then
                    CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnConditional.docx';
        }
    }

    var
        Seen: Boolean;
}

// The parent breaks and also declares OnPostDataItem.
report 97307 "NBN Break And Post"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;

            trigger OnPostDataItem()
            begin
                Posts += 1;
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnBreakPost.docx';
        }
    }

    var
        Posts: Integer;
}

// An RDLC layout; the parent breaks.
report 97308 "NBN Rdlc No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/NbnRdlc.rdl';
        }
    }
}

// Four levels; the parent breaks.
report 97309 "NBN Four No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
                dataitem(G; Integer)
                {
                    DataItemTableView = where(Number = const(1));
                    column(GNum; Number) { }
                    dataitem(H; Integer)
                    {
                        DataItemTableView = where(Number = const(1));
                        column(HNum; Number) { }
                    }
                }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnFour.docx';
        }
    }
}

// The probe's "nested, no rows" with an OnPreReport trigger.
report 97310 "NBN No Rows PreReport"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnPreReport.docx';
        }
    }

    trigger OnPreReport()
    begin
        Pre += 1;
    end;

    var
        Pre: Integer;
}

// Two levels where the child is the parent's sibling, not nested: two top-level items, the first breaks.
report 97311 "NBN Siblings First Breaks"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
        dataitem(S; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(SNum; Number) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnSiblings.docx';
        }
    }
}

// The parent breaks and the child declares a trigger.
report 97312 "NBN Child Trigger"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }

                trigger OnAfterGetRecord()
                begin
                    Rows += 1;
                end;
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnChildTrigger.docx';
        }
    }

    var
        Rows: Integer;
}

// The probe's "nested, no rows" with its items on another table.
report 97313 "NBN Other Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; "NBN Row")
        {
            column(PCode; Code) { }
            dataitem(C; "NBN Row")
            {
                column(CCode; Code) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnOtherTable.docx';
        }
    }
}

// The probe's "nested, no rows" with another view of the parent.
report 97314 "NBN Other View"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(2));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnOtherView.docx';
        }
    }
}

// The probe's "view empty": the parent's view matches no row.
report 97315 "NBN View Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&2'));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnViewEmpty.docx';
        }
    }
}

// The probe's "three levels, view empty".
report 97316 "NBN Three View Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&2'));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
                dataitem(G; Integer)
                {
                    DataItemTableView = where(Number = const(1));
                    column(GNum; Number) { }
                }
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnThreeViewEmpty.docx';
        }
    }
}

// Another view of the parent that matches no row either.
report 97317 "NBN Other Empty View"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&3'));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
            }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbnOtherEmptyView.docx';
        }
    }
}

// Neighbors of an RDLC-layout report with nested data items whose parent breaks in OnPreDataItem, saved by Report.SaveAs
// (al-runner issue 9798; corpus pull request 1717, reports/layouts-word-render/WrSaveAsNestedNoRows.al, report 91748).
// Report 97401 is the probe's shape; the others change one fact each.
table 97400 "NBR Row"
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

report 97401 "NBR Rdlc No Rows"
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
            LayoutFile = './src/Nbr97401.rdl';
        }
    }
}

report 97402 "NBR Rdlc Rows"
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
            Type = RDLC;
            LayoutFile = './src/Nbr97402.rdl';
        }
    }
}

report 97403 "NBR Rdlc View Empty"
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
            Type = RDLC;
            LayoutFile = './src/Nbr97403.rdl';
        }
    }
}

report 97404 "NBR Rdlc Skip"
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

            trigger OnAfterGetRecord()
            begin
                CurrReport.Skip();
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/Nbr97404.rdl';
        }
    }
}

report 97405 "NBR Rdlc Three"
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
            Type = RDLC;
            LayoutFile = './src/Nbr97405.rdl';
        }
    }
}

report 97406 "NBR Excel No Rows"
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
            Type = Excel;
            LayoutFile = './src/Nbr97406.xlsx';
        }
    }
}

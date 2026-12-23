report 77210 "NB RP Flat"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77211 "NB RP Plain"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77212 "NB RP Zero"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 0;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77213 "NB RP Skip"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            begin
                if Id = 1 then
                    CurrReport.Skip();
            end;
        }
    }
}

report 77214 "NB RP Tree"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }

            dataitem(C; "NB RP Child")
            {
                DataItemLink = ParentId = field(Id);
                column(ChildNo; LineNo) { }
            }
        }
    }
}

report 77215 "NB RP Bare Child"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }

            dataitem(C; "NB RP Child")
            {
                DataItemLink = ParentId = field(Id);
            }
        }
    }
}

report 77216 "NB RP Grand"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }

            dataitem(C; "NB RP Child")
            {
                DataItemLink = ParentId = field(Id);
                column(ChildNo; LineNo) { }
                dataitem(G; "NB RP Grand")
                {
                    DataItemLink = ParentId = field(ParentId), ChildNo = field(LineNo);
                    column(GrandNo; LineNo) { }
                }
            }
        }
    }
}

report 77217 "NB RP Proc"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;
    ProcessingOnly = true;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77218 "NB RP Extended"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

reportextension 77219 "NB RP Extension" extends "NB RP Extended"
{
    dataset
    {
        add(R)
        {
            column(Twice; Id * 2) { }
        }
    }
}

report 77220 "NB RP Multi"
{
    UsageCategory = None;
    UseRequestPage = false;
    ExcelLayoutMultipleDataSheets = true;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77221 "NB RP Multi Excel"
{
    UsageCategory = None;
    UseRequestPage = false;
    ExcelLayoutMultipleDataSheets = true;
    DefaultRenderingLayout = Sheet;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Sheet)
        {
            Type = Excel;
            LayoutFile = 'Multi.xlsx';
        }
    }
}

report 77222 "NB RP Inherent"
{
    UsageCategory = None;
    UseRequestPage = false;
    InherentPermissions = X;
    InherentEntitlements = X;
    ProcessingOnly = true;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    trigger OnPostReport()
    var
        Side: Record "NB RP Side";
    begin
        Side.Id := 1;
        Side.Insert();
    end;
}

report 77223 "NB RP Inherent Save"
{
    UsageCategory = None;
    UseRequestPage = false;
    InherentPermissions = X;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

report 77224 "NB RP Laid Out"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;
    DefaultRenderingLayout = Sheet;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Sheet)
        {
            Type = Excel;
            LayoutFile = 'Multi.xlsx';
        }
    }
}


report 77225 "NB RP Word Laid Out"
{
    UsageCategory = None;
    MaximumDatasetSize = 2;
    UseRequestPage = false;
    DefaultRenderingLayout = Doc;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Doc)
        {
            Type = Word;
            LayoutFile = 'Probe.docx';
        }
    }
}

report 77226 "NB RP Paged"
{
    UsageCategory = None;
    MaximumDatasetSize = 2;
    DefaultRenderingLayout = Doc;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Doc)
        {
            Type = Word;
            LayoutFile = 'Probe.docx';
        }
    }
}

report 77227 "NB RP Detail Bare"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            PrintOnlyIfDetail = true;
            column(Id; Id) { }

            dataitem(C; "NB RP Child")
            {
                DataItemLink = ParentId = field(Id);
            }
        }
    }
}

report 77228 "NB RP Zero Extended"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 0;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}

reportextension 77229 "NB RP Zero Extension" extends "NB RP Zero Extended"
{
    dataset
    {
        add(R)
        {
            column(Twice; Id * 2) { }
        }
    }
}

report 77229 "NB RP Paged Excel"
{
    UsageCategory = None;
    MaximumDatasetSize = 2;
    DefaultRenderingLayout = Sheet;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Sheet)
        {
            Type = Excel;
            LayoutFile = 'Multi.xlsx';
        }
    }
}

report 77230 "NB RP Paged Error"
{
    UsageCategory = None;
    MaximumDatasetSize = 2;
    DefaultRenderingLayout = Doc;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(Doc)
        {
            Type = Word;
            LayoutFile = 'Probe.docx';
        }
    }

    trigger OnPreReport()
    begin
        Error('NB RP before the data items');
    end;
}

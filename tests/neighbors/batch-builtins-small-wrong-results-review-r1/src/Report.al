report 79251 "LT AM Word Rpt"
{
    DefaultRenderingLayout = PrbWordLayout;

    dataset
    {
        dataitem(AmRow; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = filter(1 .. 3));
            column(AmNum; Number)
            {
            }
            column(AmReq; ReqText)
            {
            }
            column(AmMark; 'AMMARK')
            {
            }
        }
    }

    rendering
    {
        layout(PrbWordLayout)
        {
            Type = Word;
            LayoutFile = './reports/layouts-saveas/LtAmWordLayout.docx';
        }
    }

    var
        ReqText: Text[30];
}


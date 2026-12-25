report 97617 "NBR TrigSecond"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97716 "NBR TrigSecond X1" extends "NBR TrigSecond"
{
    RDLCLayout = './NbrLayout22.rdlc';
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('ExtPre'); end;
}

reportextension 97717 "NBR TrigSecond X2" extends "NBR TrigSecond"
{
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('ExtPre'); end;
}

report 97618 "NBR ExtRendering"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(NumCol; Number) { }
            trigger OnAfterGetRecord() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Row'); end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
}

reportextension 97718 "NBR ExtRendering X1" extends "NBR ExtRendering"
{
    RDLCLayout = './NbrLayout23.rdlc';
    rendering { layout(NbrExtLayout) { Type = Word; LayoutFile = './NbrLayout16.docx'; } }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('ExtPre'); end;
}

reportextension 97719 "NBR Other App Run Base X1" extends "NBR Other App Run Base"
{
    RDLCLayout = './NbrLayout24.rdlc';
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('ExtPre'); end;
}

report 97641 "NBR ExtImg Image On"
{
    UsageCategory = None;
    UseRequestPage = false;
    EnableExternalImages = true;
    RDLCLayout = './NbrLayout25.rdlc';
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
            column(ImageUrl; ImageUrl) { }
            trigger OnAfterGetRecord()
            var Seen: Codeunit "NBR Seen";
            begin
                ImageUrl := 'http://127.0.0.1:9/none.png';
                Seen.Add('Row');
            end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
    var
        ImageUrl: Text;
}

report 97642 "NBR ExtImg Image Off"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './NbrLayout26.rdlc';
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(Number; Number) { }
            column(ImageUrl; ImageUrl) { }
            trigger OnAfterGetRecord()
            var Seen: Codeunit "NBR Seen";
            begin
                ImageUrl := 'http://127.0.0.1:9/none.png';
                Seen.Add('Row');
            end;
        }
    }
    trigger OnPreReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Pre'); end;
    trigger OnPostReport() var Seen: Codeunit "NBR Seen"; begin Seen.Add('Post'); end;
    var
        ImageUrl: Text;
}

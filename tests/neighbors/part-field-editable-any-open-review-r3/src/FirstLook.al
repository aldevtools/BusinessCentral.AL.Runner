table 50430 "NB PFB Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Open; Boolean) { }
        field(3; Status; Option) { OptionMembers = Open,Released; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50431 "NB PFB Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Head; Code[10]) { }
        field(2; Quantity; Integer) { }
    }
    keys { key(PK; Head) { Clustered = true; } }
}

page 50430 "NB PFB Lines"
{
    PageType = ListPart;
    SourceTable = "NB PFB Line";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(Free; FreeValue) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    var
        FreeValue: Integer;
}

page 50431 "NB PFB Line Card"
{
    PageType = CardPart;
    SourceTable = "NB PFB Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(Free; FreeValue) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    var
        FreeValue: Integer;
}

page 50432 "NB PFB CLP"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50433 "NB PFB CCP"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50434 "NB PFB CUL"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50435 "NB PFB CSL"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Shown) { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; Editable = false; }
            part(EdLater; "NB PFB Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdEnLater; "NB PFB Lines") { ApplicationArea = All; Enabled = Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50436 "NB PFB CLM"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50437 "NB PFB CMV"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Next();
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50438 "NB PFB DLP"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50439 "NB PFB DCP"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50440 "NB PFB DUL"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50441 "NB PFB DSL"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Shown) { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; Editable = false; }
            part(EdLater; "NB PFB Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdEnLater; "NB PFB Lines") { ApplicationArea = All; Enabled = Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50442 "NB PFB DLM"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50443 "NB PFB DMV"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFB Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdEnRow; "NB PFB Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Enabled = Rec.Open; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Next();
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

codeunit 50430 "NB PFB Opens Two"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Reads: Text;
        Ctl: Text;

    local procedure Initialize(Lines: Integer; NewCtl: Text)
    var
        Head: Record "NB PFB Head";
        Line: Record "NB PFB Line";
        I: Integer;
    begin
        Head.DeleteAll(false);
        Line.DeleteAll(false);
        for I := 1 to 3 do begin
            Head."No." := 'H' + Format(I);
            Head.Open := true;
            Head.Status := Head.Status::Released;
            Head.Insert(false);
            if I <= Lines then begin
                Line.Head := Head."No.";
                Line.Quantity := I;
                Line.Insert(false);
            end;
        end;
        Reads := '';
        Ctl := NewCtl;
    end;

    local procedure Check(Want: Text)
    begin
        if Reads <> Want then
            Error('want <%1> got <%2>', Want, Reads);
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure PartC(var Host: TestPage "NB PFB CLP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseC(var Host: TestPage "NB PFB CLP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartC(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartC(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalC(var Host: TestPage "NB PFB CLP")
    begin
        UseC(Host);
    end;

    local procedure PartCCP(var Host: TestPage "NB PFB CCP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseCCP(var Host: TestPage "NB PFB CCP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCCP(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartCCP(Host);
    end;

    [ModalPageHandler]
    procedure ModalCCP(var Host: TestPage "NB PFB CCP")
    begin
        UseCCP(Host);
    end;

    local procedure PartDCP(var Host: TestPage "NB PFB DCP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseDCP(var Host: TestPage "NB PFB DCP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartDCP(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartDCP(Host);
    end;

    [ModalPageHandler]
    procedure ModalDCP(var Host: TestPage "NB PFB DCP")
    begin
        UseDCP(Host);
    end;

    local procedure PartCLM(var Host: TestPage "NB PFB CLM")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseCLM(var Host: TestPage "NB PFB CLM")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCLM(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartCLM(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCLM(var Host: TestPage "NB PFB CLM")
    begin
        UseCLM(Host);
    end;

    local procedure PartCMV(var Host: TestPage "NB PFB CMV")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseCMV(var Host: TestPage "NB PFB CMV")
    begin
        Reads += 'first=';
        PartCMV(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartCMV(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCMV(var Host: TestPage "NB PFB CMV")
    begin
        UseCMV(Host);
    end;

    local procedure PartCUL(var Host: TestPage "NB PFB CUL")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseCUL(var Host: TestPage "NB PFB CUL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCUL(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartCUL(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCUL(var Host: TestPage "NB PFB CUL")
    begin
        UseCUL(Host);
    end;

    local procedure PartDUL(var Host: TestPage "NB PFB DUL")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseDUL(var Host: TestPage "NB PFB DUL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartDUL(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartDUL(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalDUL(var Host: TestPage "NB PFB DUL")
    begin
        UseDUL(Host);
    end;

    local procedure PartCSL(var Host: TestPage "NB PFB CSL")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'EnLater':
                Reads += YN(Host.EdEnLater.Quantity.Editable()) + YN(Host.EdEnLater.Free.Editable()) + '/' + YN(Host.EdEnLater.Quantity.Enabled()) + YN(Host.EdEnLater.Free.Enabled());
        end;
    end;

    local procedure UseCSL(var Host: TestPage "NB PFB CSL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCSL(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartCSL(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'EnLater':
                Reads += ' past=' + YN(Host.EdEnLater.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCSL(var Host: TestPage "NB PFB CSL")
    begin
        UseCSL(Host);
    end;

    local procedure PartDSL(var Host: TestPage "NB PFB DSL")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'EnLater':
                Reads += YN(Host.EdEnLater.Quantity.Editable()) + YN(Host.EdEnLater.Free.Editable()) + '/' + YN(Host.EdEnLater.Quantity.Enabled()) + YN(Host.EdEnLater.Free.Enabled());
        end;
    end;

    local procedure UseDSL(var Host: TestPage "NB PFB DSL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartDSL(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartDSL(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'EnLater':
                Reads += ' past=' + YN(Host.EdEnLater.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalDSL(var Host: TestPage "NB PFB DSL")
    begin
        UseDSL(Host);
    end;

    local procedure PartD(var Host: TestPage "NB PFB DLP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'EnRow':
                Reads += YN(Host.EdEnRow.Quantity.Editable()) + YN(Host.EdEnRow.Free.Editable()) + '/' + YN(Host.EdEnRow.Quantity.Enabled()) + YN(Host.EdEnRow.Free.Enabled());
        end;
    end;

    local procedure UseD(var Host: TestPage "NB PFB DLP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartD(Host);
        Host.Reopen.Invoke();
        Reads += ' reopen=';
        PartD(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'EnRow':
                Reads += ' past=' + YN(Host.EdEnRow.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalD(var Host: TestPage "NB PFB DLP")
    begin
        UseD(Host);
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure RunModal_RowFalse()
    begin
        Initialize(3, 'RowFalse');
        Page.RunModal(Page::"NB PFB CLP");
        Check('row=H1 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure CardPartRunModal_RowFalse()
    begin
        Initialize(3, 'RowFalse');
        Page.RunModal(Page::"NB PFB CCP");
        Check('row=H1 first=NN/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalDCP')]
    procedure CardPartRunModal_RowFalse_Doc()
    begin
        Initialize(3, 'RowFalse');
        Page.RunModal(Page::"NB PFB DCP");
        Check('row=H1 first=NN/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure CardPartRunModalRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFB CCP", Head);
        Check('row=H1 first=YY/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure CardPartLookup_True()
    begin
        Initialize(3, 'True');
        if Page.RunModal(Page::"NB PFB CCP") = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure CardPartLookupRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        if Page.RunModal(Page::"NB PFB CCP", Head) = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure CardPartVarLookup_True()
    var
        HostPage: Page "NB PFB CCP";
    begin
        Initialize(3, 'True');
        HostPage.LookupMode(true);
        if HostPage.RunModal() = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure NoPartRowRunModal_RowFalse()
    begin
        Initialize(0, 'RowFalse');
        Page.RunModal(Page::"NB PFB CLP");
        Check('row=H1 first=NN/YY reopen=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure NoPartRowRunModalRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(0, 'RowTrue');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFB CLP", Head);
        Check('row=H1 first=YY/YY reopen=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure SetTableView_RowFalse()
    var
        Head: Record "NB PFB Head";
        HostPage: Page "NB PFB CLP";
    begin
        Initialize(3, 'RowFalse');
        Head.SetRange("No.", 'H2', 'H3');
        HostPage.SetTableView(Head);
        HostPage.RunModal();
        Check('row=H2 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure SetTableViewRec_RowTrue()
    var
        Head: Record "NB PFB Head";
        HostPage: Page "NB PFB CLP";
    begin
        Initialize(3, 'RowTrue');
        Head.SetRange("No.", 'H2', 'H3');
        HostPage.SetTableView(Head);
        Head.Get('H2');
        HostPage.SetRecord(Head);
        HostPage.RunModal();
        Check('row=H2 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCLM')]
    procedure CodeLookup_RowFalse()
    var
        HostPage: Page "NB PFB CLM";
    begin
        Initialize(3, 'RowFalse');
        HostPage.RunModal();
        Check('row=H1 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCLM')]
    procedure CodeLookupRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFB CLM", Head);
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCMV')]
    procedure Moved_RowFalse()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowFalse');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFB CMV", Head);
        Check('first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure Unlinked_True()
    begin
        Initialize(1, 'True');
        Page.RunModal(Page::"NB PFB CUL");
        Check('row=H1 first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure Unlinked_RowTrue()
    begin
        Initialize(1, 'RowTrue');
        Page.RunModal(Page::"NB PFB CUL");
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure Unlinked_RowFalse()
    begin
        Initialize(1, 'RowFalse');
        Page.RunModal(Page::"NB PFB CUL");
        Check('row=H1 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalDUL')]
    procedure Unlinked_RowFalse_Doc()
    begin
        Initialize(1, 'RowFalse');
        Page.RunModal(Page::"NB PFB DUL");
        Check('row=H1 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure UnlinkedRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(1, 'RowTrue');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFB CUL", Head);
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure UnlinkedLookup_True()
    begin
        Initialize(1, 'True');
        if Page.RunModal(Page::"NB PFB CUL") = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    procedure UnlinkedOpenEdit_RowFalse()
    var
        Host: TestPage "NB PFB CUL";
    begin
        Initialize(1, 'RowFalse');
        Host.OpenEdit();
        UseCUL(Host);
        Host.Close();
        Check('row=H1 first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSource_True()
    begin
        Initialize(1, 'True');
        Page.RunModal(Page::"NB PFB CSL");
        Check('row= first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSource_False()
    begin
        Initialize(1, 'False');
        Page.RunModal(Page::"NB PFB CSL");
        Check('row= first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSource_Later()
    begin
        Initialize(1, 'Later');
        Page.RunModal(Page::"NB PFB CSL");
        Check('row= first=NN/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSource_EnLater()
    begin
        Initialize(1, 'EnLater');
        Page.RunModal(Page::"NB PFB CSL");
        Check('row= first=NN/NN reopen=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalDSL')]
    procedure NoSource_True_Doc()
    begin
        Initialize(1, 'True');
        Page.RunModal(Page::"NB PFB DSL");
        Check('row= first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSourceLookup_True()
    begin
        Initialize(1, 'True');
        if Page.RunModal(Page::"NB PFB CSL") = Action::LookupOK then;
        Check('row= first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure Lookup_True()
    begin
        Initialize(3, 'True');
        if Page.RunModal(Page::"NB PFB CLP") = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalD')]
    procedure Lookup_True_Doc()
    begin
        Initialize(3, 'True');
        if Page.RunModal(Page::"NB PFB DLP") = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure LookupRec_RowTrue()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        if Page.RunModal(Page::"NB PFB CLP", Head) = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalD')]
    procedure LookupRec_RowTrue_Doc()
    var
        Head: Record "NB PFB Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        if Page.RunModal(Page::"NB PFB DLP", Head) = Action::LookupOK then;
        Check('row=H1 first=YY/YY reopen=YY/YY past=Y');
    end;

    [Test]
    procedure New_True()
    var
        Host: TestPage "NB PFB CLP";
    begin
        Initialize(3, 'True');
        Host.OpenNew();
        UseC(Host);
        Host.Close();
        Check('row= first=YY/YY reopen=YY/YY past=N');
    end;

    [Test]
    procedure New_RowTrue()
    var
        Host: TestPage "NB PFB CLP";
    begin
        Initialize(3, 'RowTrue');
        Host.OpenNew();
        UseC(Host);
        Host.Close();
        Check('row= first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    procedure New_EnRow()
    var
        Host: TestPage "NB PFB CLP";
    begin
        Initialize(3, 'EnRow');
        Host.OpenNew();
        UseC(Host);
        Host.Close();
        Check('row= first=YY/NN reopen=YY/NN past=N');
    end;

    [Test]
    procedure New_True_Doc()
    var
        Host: TestPage "NB PFB DLP";
    begin
        Initialize(3, 'True');
        Host.OpenNew();
        UseD(Host);
        Host.Close();
        Check('row= first=YY/YY reopen=YY/YY past=N');
    end;

    [Test]
    procedure New_RowTrue_Doc()
    var
        Host: TestPage "NB PFB DLP";
    begin
        Initialize(3, 'RowTrue');
        Host.OpenNew();
        UseD(Host);
        Host.Close();
        Check('row= first=NN/YY reopen=NN/YY past=N');
    end;

    [Test]
    procedure NewCardPart_True()
    var
        Host: TestPage "NB PFB CCP";
    begin
        Initialize(3, 'True');
        Host.OpenNew();
        UseCCP(Host);
        Host.Close();
        Check('row= first=NY/YY reopen=NY/YY');
    end;

    [Test]
    procedure NewCardPart_RowTrue()
    var
        Host: TestPage "NB PFB CCP";
    begin
        Initialize(3, 'RowTrue');
        Host.OpenNew();
        UseCCP(Host);
        Host.Close();
        Check('row= first=NN/YY reopen=NN/YY');
    end;

    [Test]
    procedure NewUnlinked_True()
    var
        Host: TestPage "NB PFB CUL";
    begin
        Initialize(1, 'True');
        Host.OpenNew();
        UseCUL(Host);
        Host.Close();
        Check('row= first=YY/YY reopen=YY/YY past=Y');
    end;
}

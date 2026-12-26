// The ports of the neighbor shapes. The log records each trigger in the order it ran.
xmlport 50110 "NB Elem"
{
    // Elements with the trigger, then one without.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Num; Row.Num) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Num', Format(Row.Num, 0, 9)); case Log.ModeOf('Num') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50111 "NB Attr"
{
    // Attributes with the trigger, then elements.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldattribute(Id; Row.Id) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldattribute(Txt; Row.Txt) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldattribute(Num; Row.Num) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Num', Format(Row.Num, 0, 9)); case Log.ModeOf('Num') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50112 "NB Attr Plain"
{
    // Attributes without a trigger.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldattribute(Id; Row.Id) { Occurrence = Optional;  }
                fieldattribute(Txt; Row.Txt) { Occurrence = Optional;  }
                fieldattribute(Rel; Row.Rel) { Occurrence = Optional;  }
                fieldattribute(Tim; Row.Tim) { Occurrence = Optional;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50113 "NB Temp Plain"
{
    // A temporary table element, no trigger.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                UseTemporary = true;
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero;  }
                fieldelement(Num; Row.Num) { MinOccurs = Zero;  }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Format(Row.Id) + ' ' + Row.Txt + ' ' + Row.Own); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50114 "NB VarText"
{
    // Format = VariableText.
    Format = VariableText;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50115 "NB FixText"
{
    // Format = FixedText.
    Format = FixedText;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { Width = 2; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { Width = 5; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50116 "NB Wrapped"
{
    // The field element stands in a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                textelement(Wrap) { fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; } }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50117 "NB Legacy"
{
    // FormatEvaluate = Legacy, a blank Time.
    Format = Xml; FormatEvaluate = Legacy;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50118 "NB RecordId"
{
    // A RecordId field with OnValidate, a type that is not measured.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Bin; Row.Bin) { trigger OnAfterAssignField() begin Log.Add('A.Bin'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50119 "NB Ext Trigger"
{
    // The field has validate triggers of a table extension.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Base Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50120 "NB Ext Relation"
{
    // The field has a TableRelation of a table extension.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Base Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Rel; Row.Rel) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Rel', Format(Row.Rel, 0, 9)); case Log.ModeOf('Rel') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50121 "NB Rec Temp"
{
    // A table element without UseTemporary that gets a temporary record.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Format(Row.Id) + ' ' + Row.Txt + ' ' + Row.Own); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50122 "NB Outer Field"
{
    // A field element of the outer record inside the nested table element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                tableelement(Inner; "NB Rel")
                {
                    MinOccurs = Zero;
                    fieldelement(Code; Inner.Code) { }
                    fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50123 "NB Nested After"
{
    // A nested table element after the fields.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                tableelement(Inner; "NB Rel")
                {
                    MinOccurs = Zero;
                    fieldelement(Code; Inner.Code) { }
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50124 "NB Text Break"
{
    // Break in OnAfterAssignVariable of a text element, not in a field node.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                textelement(Head) { trigger OnAfterAssignVariable() begin Log.Add('A.Head'); currXMLport.Break(); end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50125 "NB No Validate"
{
    // FieldValidate = No, the trigger asks for Break before the last field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { FieldValidate = No; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Num; Row.Num) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50126 "NB Issue Attr"
{
    // An attribute with the trigger into a field without validation.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Row.Own); end; }
                fieldelement(Id; Row.Id) { }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50127 "NB Issue Elem"
{
    // An element with the trigger into a field without validation.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Row.Own); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50128 "NB Issue Temp"
{
    // FieldValidate = Yes on a temporary table element, no trigger on the node.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                UseTemporary = true;
                fieldattribute(Id; Row.Id) { }
                fieldattribute(Rel; Row.Rel) { FieldValidate = Yes; }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Row.Rel); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50129 "NB VarText Time"
{
    // A Time column without validation, FormatEvaluate = Xml.
    Format = VariableText; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Pln; Row.Pln) { }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50130 "NB FixText Time"
{
    // A Time column without validation, FormatEvaluate = Xml.
    Format = FixedText; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { Width = 2; }
                fieldelement(Pln; Row.Pln) { Width = 8; }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50131 "NB Wrapped Time"
{
    // The Time element stands in a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Wrap) { fieldelement(Pln; Row.Pln) { } }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

import ballerinax/rabbitmq;

public type TaxCalcMessage record {|
    *rabbitmq:AnydataMessage;
    InvoiceFromWebApp content;
|};

public type IntermediateMessage record {|
    *rabbitmq:AnydataMessage;
    InvoiceWithTax content;
|};

public type InvoiceFromWebApp record {|
    *InvoiceInternal;
    LineItemFromWebApp[] lineItems;
|};

type InvoiceInternal record {|
    string invoiceNumber;
    string date;
    string clientName;
    string clientAddress;
    string clientStateCode;
|};

public type LineItemFromWebApp record {|
    string itemCode;
    string description;
    float unitPrice;
    int quantity;
|};

public type InvoiceForTaxAPI record {|
    string customer_state_code;
    LineItemForTaxAPI[] items;
|};

public type LineItemForTaxAPI record {|
    string code;
    float price_per_unit;
    int quantity;
|};

public type LineItemTaxFromTaxAPI record {|
    string code;
    float tax;
|};

public type InvoiceWithTax record {|
    *InvoiceInternal;
    LineItemWithTax[] lineItems;
    float totalAmount;
    string pdfFilePath?;
|};

public type LineItemWithTax record {|
    *LineItemFromWebApp;
    float tax;
    float subtotal;
|};

public type TaxSubmission record {|
    string invoice_id;
    string date;
    float total_tax;
|};

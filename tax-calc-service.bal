import ballerina/log;
import ballerinax/rabbitmq;

// TODO: make things isolated

// TODO: explore using publisher/ consumer with transactions - https://ballerina.io/learn/by-example/rabbitmq-transaction-producer/
@rabbitmq:ServiceConfig {
    queueName: TAX_CALC_QUEUE,
    config: {
        durable: true,
        arguments: generateDLXArgs(TAX_CALC_EXCHANGE, TAX_CALC_RETRY_ROUTING, false)
    }
}
service on new rabbitmq:Listener(rabbitmq:DEFAULT_HOST, rabbitmq:DEFAULT_PORT) {
    remote function onMessage(TaxCalcMessage message) returns error? {
        InvoiceFromWebApp invoiceFromWebApp = message.content;
        string invoiceNumber = invoiceFromWebApp.invoiceNumber;
        log:printInfo(string `Invoice ${invoiceNumber}: Recieved for tax calculation`);

        // Step 1: Calculate line item taxes
        LineItemTaxFromTaxAPI[]|error calcTaxResponse = calculateTax(invoiceFromWebApp);
        if calcTaxResponse is error {
            log:printError(string `Invoice ${invoiceNumber}: Failed to calculate tax`, calcTaxResponse);
            check retryOnFailure(message, invoiceNumber);
            return;
        }
        InvoiceWithTax invoiceWithTax = computeInvoiceWithTax(invoiceFromWebApp, calcTaxResponse);

        log:printInfo(string `Invoice ${invoiceNumber}: Calculated tax successfully`);
        check rabbitmqClient->publishMessage({
            content: invoiceWithTax,
            routingKey: PDF_GEN_ROUTING,
            exchange: PDF_GEN_EXCHANGE
        });
    }
}

function calculateTax(InvoiceFromWebApp invoiceFromWebApp) returns LineItemTaxFromTaxAPI[]|error {
    InvoiceForTaxAPI invoiceForTaxAPI = {
        customer_state_code: invoiceFromWebApp.clientStateCode,
        items: invoiceFromWebApp.lineItems.'map((item) => {
            code: item.itemCode,
            price_per_unit: item.unitPrice,
            quantity: item.quantity
        })
    };
    return taxClient->/calculate\-lineitem\-tax.post(invoiceForTaxAPI);
}

function computeInvoiceWithTax(InvoiceFromWebApp invoiceFromWebApp, LineItemTaxFromTaxAPI[] taxes) returns InvoiceWithTax {
    LineItemWithTax[] lineItems = from LineItemFromWebApp item in invoiceFromWebApp.lineItems
        join LineItemTaxFromTaxAPI itemTax in taxes
                                    on item.itemCode equals itemTax.code
        select {
            ...item,
            tax: itemTax.tax,
            subtotal: (item.unitPrice * item.quantity) + itemTax.tax
        };
    return {
        invoiceNumber: invoiceFromWebApp.invoiceNumber,
        date: invoiceFromWebApp.date,
        clientName: invoiceFromWebApp.clientName,
        clientAddress: invoiceFromWebApp.clientAddress,
        clientStateCode: invoiceFromWebApp.clientStateCode,
        lineItems,
        totalAmount: lineItems.reduce(
            function(float total, LineItemWithTax item) returns float {
            return total + (item.unitPrice * item.quantity) + item.tax;
        }, 0.0)
    };
}

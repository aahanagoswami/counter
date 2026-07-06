const { CloudBillingClient } = require('@google-cloud/billing');
const billingClient = new CloudBillingClient();

exports.stopBilling = async (event, context) => {
  console.log('Received budget Pub/Sub event:', event);

  const pubsubData = event.data
    ? Buffer.from(event.data, 'base64').toString()
    : null;

  if (!pubsubData) {
    console.error('No data found in Pub/Sub event.');
    return;
  }

  console.log('Decoded Pub/Sub payload:', pubsubData);
  let budgetData;
  try {
    budgetData = JSON.parse(pubsubData);
  } catch (err) {
    console.error('Error parsing JSON payload:', err);
    return;
  }

  const costAmount = budgetData.costAmount;
  const budgetAmount = budgetData.budgetAmount;
  console.log(`Current Cost: ${costAmount}, Budget Limit: ${budgetAmount}`);

  // Detach billing only if the actual cost has reached or exceeded the budget limit
  if (costAmount >= budgetAmount) {
    const projectId = process.env.GCP_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
    if (!projectId) {
      console.error('Project ID environment variable (GCP_PROJECT or GOOGLE_CLOUD_PROJECT) not found.');
      return;
    }

    console.log(`Detaching billing account from project: ${projectId}`);
    try {
      const name = `projects/${projectId}/billingInfo`;
      const [result] = await billingClient.updateBillingInfo({
        name: name,
        billingInfo: { billingAccountName: '' }, // Set to empty string to detach
      });
      console.log(`Successfully detached billing account:`, result);
    } catch (error) {
      console.error(`Failed to detach billing account:`, error);
      throw error;
    }
  } else {
    console.log('Spend is within budget limit. No action taken.');
  }
};

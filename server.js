const express = require("express");
const Stripe = require("stripe");
const path = require("path");

// The Stripe secret key comes from the STRIPE_SECRET_KEY environment variable.
// Never write it in this file: the repository is public.
if (!process.env.STRIPE_SECRET_KEY) {
  console.error("Set the STRIPE_SECRET_KEY environment variable before starting the server.");
  process.exit(1);
}
const stripe = Stripe(process.env.STRIPE_SECRET_KEY);

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname))); // serve your HTML/CSS/JS files

// Create a PaymentIntent
app.post("/create-payment-intent", async (req, res) => {
  try {
    const { amount } = req.body; // amount in agorot (smallest ILS unit)

    const paymentIntent = await stripe.paymentIntents.create({
      amount: Math.round(amount),
      currency: "ils",
    });

    res.json({ clientSecret: paymentIntent.client_secret });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Server running at http://localhost:${PORT}`);
});

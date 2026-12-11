
require('dotenv').config();


const express = require('express');
const reflectionRouter = require('./routes/reflection');
const encouragementRouter = require('./routes/encouragement');

const app = express();
const PORT = process.env.PORT || 3000;

const cors = require('cors');

app.use(express.json());
app.use(cors());

app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    message: 'ImpulseStop backend is running!',
  });
});

app.use('/reflection', reflectionRouter);
app.use('/encouragement', encouragementRouter);

app.listen(PORT, () => {
  console.log(`Backend server running on port ${PORT}`);
});

const { MongoClient } = require('mongodb');
const uri = "mongodb+srv://Haseeb0440:Haseeb0440@cluster0.2lpemqh.mongodb.net/medichain_hms?retryWrites=true&w=majority";

async function checkValidators() {
  const client = new MongoClient(uri);
  try {
    await client.connect();
    const db = client.db('medichain_hms');
    
    const collections = await db.listCollections().toArray();
    for (const col of collections) {
      if (col.name === 'doctors') {
        console.log(`\n--- Validator for ${col.name} ---`);
        console.log(JSON.stringify(col.options.validator, null, 2));
      }
    }
  } catch (err) {
    console.error(err);
  } finally {
    await client.close();
  }
}
checkValidators();

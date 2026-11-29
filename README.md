# PhoneWise

PhoneWise is an iOS application that allows users to look up unfamiliar phone numbers and retrieve information about them. The application uses the Numverify API to validate phone numbers and provide available information such as carrier, line type, country, and region.

Users can also revisit their previous lookups and personally flag numbers for future reference.

Developed as a group project for CPSC 411 – IOS App Programming at California State University, Fullerton.

## Features

- Real-time phone number lookup using the Numverify API.
- Country code picker and clipboard paste for national and international phone numbers.
- Quick access to the three most recent saved lookups.
- Phone number validation and carrier information.
- Three color-coded result classifications:
  - Blue — Valid Number
  - Yellow — Caution (premium-rate number)
  - Red — Invalid Number
- Persistent lookup history.
- Personal reporting and removal of reported numbers.
- Automatic saving and restoration of application data.
- Input validation and API error handling.

## Application Screens

| Screen | Description |
|---|---|
| Lookup | Enter or paste a phone number and access the three most recent saved lookups. |
| Result | View the validation status, available number information, and lookup findings. |
| History | View and delete previous phone number lookups. |
| Reported | View and manage personally flagged phone numbers and their report dates. |

## Technologies Used

- Swift
- SwiftUI
- Xcode
- Numverify API
- URLSession
- JSONEncoder and JSONDecoder
- FileManager
- Figma
- Git and GitHub

## Application Design

The original application mockups were created using Figma.

[Figma – PhoneWise Application Design](https://www.figma.com/design/RBYzBAuoZWm52hf6yhEXhv/CPSC-411-Project?node-id=0-1&t=kHK6569QtMa8e1I2-1)

## Backend Implementation

### Web API

PhoneWise communicates with the Numverify API through asynchronous HTTPS requests using Swift's URLSession. Incoming JSON responses are decoded and converted into the application's data model.

Phone numbers are normalized and checked for acceptable formatting before an API request is made. Choose a country in the picker for a national number, using its normal national format. Typed or pasted international numbers beginning with `+` and a country calling code use that code instead of the picker.

### Persistent Data Storage

Lookup history and personal reports are stored locally using a JSON file in the application's Application Support directory.

Data is automatically saved whenever a lookup is completed, a history entry is deleted, or a personal report is added or removed. Saved data is restored when the application is reopened.

Personal reports are stored independently from lookup history, allowing users to delete previous lookups without losing their reported numbers.

## Running the Application

### Requirements

- macOS with Xcode installed
- iOS 18.0 or later
- Internet connection
- Numverify API key for live phone number lookups

### Setup

1. Clone the repository.
2. From the repository directory, create the local API configuration file:

       cp -n Numverify.example.xcconfig Numverify.local.xcconfig

3. Open `Numverify.local.xcconfig` and enter your Numverify API key after `NUMVERIFY_API_KEY =` without quotation marks.
4. Open `PhoneWise.xcodeproj` in Xcode.
5. Select an iPhone simulator and build and run the application.

The application can be built without an API key, but live phone number lookups will be unavailable until a key is configured.

## Known Limitations and Future Improvements

### API Key Configuration

The Numverify API key is stored in a local configuration file that is excluded from GitHub through `.gitignore` to prevent exposing private credentials in the repository.

As a result, anyone cloning the repository must configure their own Numverify API key to perform live phone number lookups. Configured application builds also contain the API key and are not intended for public distribution.

A potential future improvement would be to implement a hosted backend using a service such as Cloudflare Workers. This backend would securely store the API key, communicate with Numverify on behalf of the application, and return the results to PhoneWise. This would allow users to run the application without obtaining or configuring their own API key.

For the scope of this course project, we chose to retain the local configuration approach and demonstrate the fully configured application during our presentation.

### Phone Number Information

PhoneWise relies on information provided by Numverify. Carrier, line type, and region information may be outdated or inaccurate due to number portability and limitations in the provider's data.

Phone number validation does not determine whether a caller is trustworthy or whether a number is associated with scam activity.

### Personal Reports

Reported numbers are currently stored locally on the user's device. A future improvement could include a shared database that allows users to contribute and view community reports.

## Contributors

- Britaney Do
- Jasmine Cerasuolo
- Khandaker Mahi Ahmed
- Alessandro Garcia